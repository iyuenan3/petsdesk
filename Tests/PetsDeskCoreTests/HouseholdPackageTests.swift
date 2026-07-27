import AppKit
import Foundation
import XCTest

@testable import PetsDeskCore

final class HouseholdPackageTests: XCTestCase {
  func testValidPackageLoadsAndValidates() throws {
    let fixture = try HouseholdFixture()
    defer { fixture.remove() }

    let package = try HouseholdPackageLoader().load(from: fixture.root)
    let report = HouseholdPackageValidator().validate(package)

    XCTAssertEqual(package.manifest.id, "test-home")
    XCTAssertEqual(package.pets.map(\.manifest.id), ["pet-01"])
    XCTAssertTrue(report.isValid, report.errors.map(\.message).joined(separator: "\n"))
  }

  func testLoaderRejectsPathOutsidePackage() throws {
    let fixture = try HouseholdFixture(
      householdPetPath: "../outside"
    )
    defer { fixture.remove() }

    XCTAssertThrowsError(
      try HouseholdPackageLoader().load(from: fixture.root)
    ) { error in
      guard case HouseholdPackageLoadError.unsafePath("../outside") = error else {
        return XCTFail("unexpected error: \(error)")
      }
    }
  }

  func testRecoveringLoaderReportsBrokenPetWithoutCrashing() throws {
    let fixture = try HouseholdFixture()
    defer { fixture.remove() }
    try FileManager.default.removeItem(
      at: fixture.petDirectory.appendingPathComponent("behavior.json")
    )

    let result = try HouseholdPackageLoader().loadRecovering(
      from: fixture.root
    )

    XCTAssertTrue(result.package.pets.isEmpty)
    XCTAssertEqual(result.rejectedPets.map(\.reference.id), ["pet-01"])
    XCTAssertTrue(result.rejectedPets[0].reason.contains("behavior.json"))
  }

  func testValidatorReportsMissingMandatoryCapability() throws {
    let fixture = try HouseholdFixture(
      capabilities: PetCapability.allCases.filter { $0 != .held }
    )
    defer { fixture.remove() }

    let package = try HouseholdPackageLoader().load(from: fixture.root)
    let report = HouseholdPackageValidator().validate(package)

    XCTAssertFalse(report.isValid)
    XCTAssertTrue(
      report.errors.contains {
        $0.code == "missing-capability"
          && $0.message.contains("held")
      }
    )
  }

  func testValidatorReportsInvalidPersonalityAndRelation() throws {
    let fixture = try HouseholdFixture(
      activity: 1.5,
      relations: [
        PetRelation(
          from: "pet-01",
          to: "missing-pet",
          attitude: .fear,
          strength: 2
        )
      ]
    )
    defer { fixture.remove() }

    let package = try HouseholdPackageLoader().load(from: fixture.root)
    let report = HouseholdPackageValidator().validate(package)
    let codes = Set(report.errors.map(\.code))

    XCTAssertTrue(codes.contains("invalid-personality-value"))
    XCTAssertTrue(codes.contains("unknown-relation-target"))
    XCTAssertTrue(codes.contains("invalid-relation-strength"))
  }

  func testValidatorReportsMissingAnimationFrame() throws {
    let fixture = try HouseholdFixture()
    defer { fixture.remove() }

    try FileManager.default.removeItem(
      at: fixture.petDirectory
        .appendingPathComponent("frames")
        .appendingPathComponent("sleep_00.png")
    )

    let package = try HouseholdPackageLoader().load(from: fixture.root)
    let report = HouseholdPackageValidator().validate(package)

    XCTAssertTrue(
      report.errors.contains {
        $0.code == "missing-animation-frame"
          && $0.path?.hasSuffix("sleep_00.png") == true
      }
    )
  }

  func testValidatorReportsOpaqueAndWrongSizedFrame() throws {
    let fixture = try HouseholdFixture()
    defer { fixture.remove() }
    let frameURL = fixture.petDirectory
      .appendingPathComponent("frames")
      .appendingPathComponent("walk_00.png")
    try writePNG(
      to: frameURL,
      width: 100,
      height: 80,
      hasAlpha: false
    )

    let package = try HouseholdPackageLoader().load(from: fixture.root)
    let report = HouseholdPackageValidator().validate(package)
    let frameIssues = report.errors.filter { $0.path?.hasSuffix("walk_00.png") == true }

    XCTAssertTrue(frameIssues.contains { $0.code == "missing-alpha-channel" })
    XCTAssertTrue(frameIssues.contains { $0.code == "frame-size-mismatch" })
  }

  func testValidatorRejectsAssetPathOutsidePetDirectory() throws {
    let fixture = try HouseholdFixture(
      frameName: "../escaped"
    )
    defer { fixture.remove() }

    let package = try HouseholdPackageLoader().load(from: fixture.root)
    let report = HouseholdPackageValidator().validate(package)

    XCTAssertTrue(
      report.errors.contains {
        $0.code == "unsafe-animation-frame-path"
      }
    )
  }
}

private final class HouseholdFixture {
  let root: URL
  let petDirectory: URL

  init(
    householdPetPath: String = "pets/pet-01",
    capabilities: [PetCapability] = [
      .walk,
      .sleep,
      .held,
      .fall,
      .land,
      .edgePeek,
      .pettingResponse,
    ],
    activity: Double = 0.5,
    relations: [PetRelation] = [],
    frameName: String? = nil
  ) throws {
    root = FileManager.default.temporaryDirectory
      .appendingPathComponent("petsdesk-tests-\(UUID().uuidString)")
    petDirectory =
      root
      .appendingPathComponent("pets")
      .appendingPathComponent("pet-01")

    try FileManager.default.createDirectory(
      at: petDirectory.appendingPathComponent("frames"),
      withIntermediateDirectories: true
    )

    let animations = Dictionary(
      uniqueKeysWithValues: (["idle"] + capabilities.map(\.rawValue)).map {
        (
          $0,
          AnimationDefinition(
            frames: [frameName ?? "\($0)_00"],
            fps: 4,
            loop: true
          )
        )
      }
    )

    let household = HouseholdManifest(
      schema: 1,
      id: "test-home",
      name: "测试家庭",
      pets: [
        PetReference(id: "pet-01", path: householdPetPath)
      ],
      defaults: HouseholdDefaults(userInactiveDelaySeconds: 300)
    )
    let pet = PetManifest(
      schema: 1,
      id: "pet-01",
      name: "占位宠物",
      species: .cat,
      art: PetArt(
        style: "placeholder",
        canvas: [240, 240],
        baseHeight: 120,
        feetAnchor: [120, 220],
        defaultFacing: .right
      ),
      capabilities: capabilities,
      animations: animations
    )
    let behavior = BehaviorProfile(
      schema: 1,
      petId: "pet-01",
      lifeStage: .adult,
      personality: PersonalityProfile(activity: activity),
      preferences: BehaviorPreferences(),
      signatureActions: []
    )
    let relationsDocument = RelationsDocument(
      schema: 1,
      relations: relations
    )

    try writeJSON(household, to: root.appendingPathComponent("household.json"))
    try writeJSON(relationsDocument, to: root.appendingPathComponent("relations.json"))

    guard householdPetPath == "pets/pet-01" else {
      return
    }

    try writeJSON(pet, to: petDirectory.appendingPathComponent("pet.json"))
    try writeJSON(behavior, to: petDirectory.appendingPathComponent("behavior.json"))
    try writePNG(
      to: petDirectory.appendingPathComponent("portrait.png"),
      width: 240,
      height: 240,
      hasAlpha: true
    )

    for animation in animations.values {
      for frame in animation.frames {
        guard !frame.contains("/") else {
          continue
        }
        try writePNG(
          to:
            petDirectory
            .appendingPathComponent("frames")
            .appendingPathComponent("\(frame).png"),
          width: 240,
          height: 240,
          hasAlpha: true
        )
      }
    }
  }

  func remove() {
    try? FileManager.default.removeItem(at: root)
  }

  private func writeJSON<T: Encodable>(_ value: T, to url: URL) throws {
    let encoder = JSONEncoder()
    encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
    let data = try encoder.encode(value)
    try data.write(to: url, options: .atomic)
  }
}

private func writePNG(
  to url: URL,
  width: Int,
  height: Int,
  hasAlpha: Bool
) throws {
  guard
    let bitmap = NSBitmapImageRep(
      bitmapDataPlanes: nil,
      pixelsWide: width,
      pixelsHigh: height,
      bitsPerSample: 8,
      samplesPerPixel: hasAlpha ? 4 : 3,
      hasAlpha: hasAlpha,
      isPlanar: false,
      colorSpaceName: .deviceRGB,
      bitmapFormat: [],
      bytesPerRow: 0,
      bitsPerPixel: 0
    ), let data = bitmap.representation(using: .png, properties: [:])
  else {
    throw CocoaError(.fileWriteUnknown)
  }
  try data.write(to: url, options: .atomic)
}
