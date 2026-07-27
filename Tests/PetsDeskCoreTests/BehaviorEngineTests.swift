import XCTest
@testable import PetsDeskCore

final class BehaviorEngineTests: XCTestCase {
    func testSpeciesTemplateCanBeOverriddenByIndividualProfile() {
        let dog = SpeciesBehaviorTemplate.resolve(
            species: .dog,
            lifeStage: .senior,
            overrides: PersonalityProfile(activity: 0.95, playfulness: 0.12)
        )

        XCTAssertEqual(dog.activity, 0.95)
        XCTAssertEqual(dog.playfulness, 0.12)
        XCTAssertGreaterThan(dog.sleepiness, 0.48)
    }

    func testPlannerFiltersActionsWithoutAssetCapability() {
        let pet = makePet(
            species: .cat,
            capabilities: [.walk, .sleep, .chaseWand]
        )
        let context = BehaviorContext(
            userActivity: .inactive,
            prop: .laser
        )

        let actions = BehaviorPlanner()
            .rankedActions(
                manifest: pet.manifest,
                behavior: pet.behavior,
                context: context
            )
            .map(\.action)

        XCTAssertFalse(actions.contains(.chaseLight))
        XCTAssertTrue(actions.contains(.walk))
    }

    func testDirectedFearRelationDoesNotBecomeSymmetric() {
        let resolver = RelationshipResolver(
            relations: [
                PetRelation(
                    from: "cat-01",
                    to: "dog-01",
                    attitude: .fear,
                    strength: 0.9
                ),
            ]
        )

        XCTAssertEqual(
            resolver.relation(from: "cat-01", to: "dog-01").attitude,
            .fear
        )
        XCTAssertEqual(
            resolver.relation(from: "dog-01", to: "cat-01").attitude,
            .ignore
        )
    }

    func testFearRelationProducesFleeCandidateWhenWalkIsAvailable() {
        let pet = makePet(species: .cat, capabilities: [.walk, .sleep])
        let relation = PetRelation(
            from: "cat-01",
            to: "dog-01",
            attitude: .fear,
            strength: 1
        )
        let context = BehaviorContext(
            userActivity: .inactive,
            needs: PetNeeds(stress: 0.8),
            nearbyPet: NearbyPetContext(
                id: "dog-01",
                relation: relation,
                normalizedDistance: 0.1
            )
        )

        let ranked = BehaviorPlanner().rankedActions(
            manifest: pet.manifest,
            behavior: pet.behavior,
            context: context
        )

        XCTAssertTrue(
            ranked.contains {
                $0.action == .flee && $0.targetPetID == "dog-01"
            }
        )
    }

    func testActiveUserMakesIdleScoreHigherThanInactiveUser() {
        let pet = makePet(species: .dog, capabilities: [.walk, .sleep, .run])
        let planner = BehaviorPlanner()

        let active = planner.rankedActions(
            manifest: pet.manifest,
            behavior: pet.behavior,
            context: BehaviorContext(userActivity: .active)
        )
        let inactive = planner.rankedActions(
            manifest: pet.manifest,
            behavior: pet.behavior,
            context: BehaviorContext(userActivity: .inactive)
        )

        XCTAssertGreaterThan(
            score(of: .idle, in: active),
            score(of: .idle, in: inactive)
        )
        XCTAssertGreaterThan(
            score(of: .walk, in: inactive),
            score(of: .walk, in: active)
        )
    }

    private func makePet(
        species: PetSpecies,
        capabilities: [PetCapability]
    ) -> (manifest: PetManifest, behavior: BehaviorProfile) {
        (
            PetManifest(
                schema: 1,
                id: "cat-01",
                name: "占位宠物",
                species: species,
                art: PetArt(
                    style: "placeholder",
                    canvas: [120, 120],
                    baseHeight: 120,
                    feetAnchor: [60, 110],
                    defaultFacing: .right
                ),
                capabilities: capabilities,
                animations: [:]
            ),
            BehaviorProfile(
                schema: 1,
                petId: "cat-01",
                lifeStage: .adult,
                personality: PersonalityProfile(),
                preferences: BehaviorPreferences(),
                signatureActions: []
            )
        )
    }

    private func score(
        of action: BehaviorAction,
        in candidates: [ScoredBehavior]
    ) -> Double {
        candidates.first { $0.action == action }?.score ?? 0
    }
}
