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
                ),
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
        relations: [PetRelation] = []
    ) throws {
        root = FileManager.default.temporaryDirectory
            .appendingPathComponent("petsdesk-tests-\(UUID().uuidString)")
        petDirectory = root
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
                        frames: ["\($0)_00"],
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
                PetReference(id: "pet-01", path: householdPetPath),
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
        FileManager.default.createFile(
            atPath: petDirectory.appendingPathComponent("portrait.png").path,
            contents: Data()
        )

        for animation in animations.values {
            for frame in animation.frames {
                FileManager.default.createFile(
                    atPath: petDirectory
                        .appendingPathComponent("frames")
                        .appendingPathComponent("\(frame).png")
                        .path,
                    contents: Data()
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
