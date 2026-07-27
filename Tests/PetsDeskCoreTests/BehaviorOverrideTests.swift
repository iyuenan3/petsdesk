import Foundation
import XCTest

@testable import PetsDeskCore

final class BehaviorOverrideTests: XCTestCase {
  func testLocalValuesOverrideOnlyFieldsThatChanged() {
    let packageProfile = BehaviorProfile(
      schema: 1,
      petId: "pet-01",
      lifeStage: .adult,
      personality: PersonalityProfile(
        activity: 0.4,
        playfulness: 0.8,
        sleepiness: 0.5
      ),
      preferences: BehaviorPreferences(
        toys: ["laser": 0.7, "treat": 0.4],
        actions: ["sleep": 1.2],
        zones: ["bottom-left"]
      ),
      signatureActions: ["loaf"]
    )
    let local = PetBehaviorOverride(
      petId: "pet-01",
      lifeStage: .senior,
      personality: PersonalityProfile(
        activity: 0.2,
        sleepiness: 0.9
      ),
      preferences: BehaviorPreferencesOverride(
        toys: ["laser": 0.1],
        zones: ["dock-right"]
      )
    )

    let merged = BehaviorOverrideMerger().merge(
      packageProfile: packageProfile,
      override: local
    )

    XCTAssertEqual(merged.lifeStage, .senior)
    XCTAssertEqual(merged.personality.activity, 0.2)
    XCTAssertEqual(merged.personality.playfulness, 0.8)
    XCTAssertEqual(merged.personality.sleepiness, 0.9)
    XCTAssertEqual(merged.preferences.toys["laser"], 0.1)
    XCTAssertEqual(merged.preferences.toys["treat"], 0.4)
    XCTAssertEqual(merged.preferences.actions["sleep"], 1.2)
    XCTAssertEqual(merged.preferences.zones, ["dock-right"])
    XCTAssertEqual(merged.signatureActions, ["loaf"])
  }

  func testLocalDirectedRelationReplacesOnlySameDirection() {
    let packageRelations = [
      PetRelation(
        from: "cat",
        to: "dog",
        attitude: .fear,
        strength: 0.8
      ),
      PetRelation(
        from: "dog",
        to: "cat",
        attitude: .playmate,
        strength: 0.6
      ),
    ]
    let localRelations = [
      PetRelation(
        from: "cat",
        to: "dog",
        attitude: .tolerate,
        strength: 0.5
      )
    ]

    let merged = BehaviorOverrideMerger().mergeRelations(
      packageRelations: packageRelations,
      localRelations: localRelations
    )

    XCTAssertEqual(
      merged.first { $0.from == "cat" && $0.to == "dog" }?.attitude,
      .tolerate
    )
    XCTAssertEqual(
      merged.first { $0.from == "dog" && $0.to == "cat" }?.attitude,
      .playmate
    )
  }

  func testLayerDefinitionAcceptsCompactStringForm() throws {
    let data = Data(#""layers/body.png""#.utf8)

    let layer = try JSONDecoder().decode(LayerDefinition.self, from: data)

    XCTAssertEqual(layer.src, "layers/body.png")
    XCTAssertNil(layer.pivot)
  }
}
