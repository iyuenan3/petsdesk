import Foundation

public struct ResolvedPersonality: Equatable, Sendable {
    public var activity: Double
    public var playfulness: Double
    public var sleepiness: Double
    public var sociability: Double
    public var humanAffinity: Double
    public var boldness: Double
    public var assertiveness: Double
    public var foodMotivation: Double
    public var curiosity: Double

    public init(
        activity: Double,
        playfulness: Double,
        sleepiness: Double,
        sociability: Double,
        humanAffinity: Double,
        boldness: Double,
        assertiveness: Double,
        foodMotivation: Double,
        curiosity: Double
    ) {
        self.activity = activity
        self.playfulness = playfulness
        self.sleepiness = sleepiness
        self.sociability = sociability
        self.humanAffinity = humanAffinity
        self.boldness = boldness
        self.assertiveness = assertiveness
        self.foodMotivation = foodMotivation
        self.curiosity = curiosity
    }
}

public enum SpeciesBehaviorTemplate {
    public static func resolve(
        species: PetSpecies,
        lifeStage: PetLifeStage,
        overrides: PersonalityProfile
    ) -> ResolvedPersonality {
        let base: ResolvedPersonality = switch species {
        case .cat:
            ResolvedPersonality(
                activity: 0.48,
                playfulness: 0.58,
                sleepiness: 0.68,
                sociability: 0.42,
                humanAffinity: 0.62,
                boldness: 0.48,
                assertiveness: 0.50,
                foodMotivation: 0.55,
                curiosity: 0.72
            )
        case .dog:
            ResolvedPersonality(
                activity: 0.62,
                playfulness: 0.72,
                sleepiness: 0.48,
                sociability: 0.72,
                humanAffinity: 0.82,
                boldness: 0.62,
                assertiveness: 0.45,
                foodMotivation: 0.76,
                curiosity: 0.64
            )
        }

        let stageActivityOffset: Double = switch lifeStage {
        case .juvenile: 0.16
        case .young: 0.10
        case .adult: 0
        case .senior: -0.20
        }
        let stageSleepOffset: Double = switch lifeStage {
        case .juvenile: 0.08
        case .young: -0.04
        case .adult: 0
        case .senior: 0.18
        }

        return ResolvedPersonality(
            activity: overrides.activity ?? clamp(base.activity + stageActivityOffset),
            playfulness: overrides.playfulness
                ?? clamp(base.playfulness + stageActivityOffset * 0.7),
            sleepiness: overrides.sleepiness ?? clamp(base.sleepiness + stageSleepOffset),
            sociability: overrides.sociability ?? base.sociability,
            humanAffinity: overrides.humanAffinity ?? base.humanAffinity,
            boldness: overrides.boldness ?? base.boldness,
            assertiveness: overrides.assertiveness ?? base.assertiveness,
            foodMotivation: overrides.foodMotivation ?? base.foodMotivation,
            curiosity: overrides.curiosity ?? base.curiosity
        )
    }

    private static func clamp(_ value: Double) -> Double {
        min(1, max(0, value))
    }
}

public enum UserActivityLevel: String, Codable, Equatable, Sendable {
    case active
    case inactive
}

public struct UserActivityPolicy: Equatable, Sendable {
    public var inactivityDelaySeconds: TimeInterval

    public init(inactivityDelaySeconds: TimeInterval = 300) {
        self.inactivityDelaySeconds = max(0, inactivityDelaySeconds)
    }

    public func level(forIdleSeconds idleSeconds: TimeInterval) -> UserActivityLevel {
        idleSeconds >= inactivityDelaySeconds ? .inactive : .active
    }
}

public enum PropKind: String, Codable, CaseIterable, Sendable {
    case laser
    case catWand = "cat-wand"
    case frisbee
    case treat
}

public enum BehaviorAction: String, Codable, CaseIterable, Sendable {
    case idle
    case walk
    case sleep
    case run
    case groom
    case swat
    case pounce
    case playBow = "play-bow"
    case fetch
    case chaseLight = "chase-light"
    case chaseWand = "chase-wand"
    case eatTreat = "eat-treat"
    case approach
    case socialRest = "social-rest"
    case avoid
    case flee
    case confront

    public var requiredCapability: PetCapability? {
        switch self {
        case .idle:
            nil
        case .approach, .socialRest, .avoid, .flee, .confront:
            .walk
        case .walk:
            .walk
        case .sleep:
            .sleep
        case .run:
            .run
        case .groom:
            .groom
        case .swat:
            .swat
        case .pounce:
            .pounce
        case .playBow:
            .playBow
        case .fetch:
            .fetch
        case .chaseLight:
            .chaseLight
        case .chaseWand:
            .chaseWand
        case .eatTreat:
            .eatTreat
        }
    }
}

public struct PetNeeds: Equatable, Sendable {
    public var energy: Double
    public var sleepPressure: Double
    public var playDrive: Double
    public var socialDrive: Double
    public var stress: Double

    public init(
        energy: Double = 0.6,
        sleepPressure: Double = 0.3,
        playDrive: Double = 0.5,
        socialDrive: Double = 0.4,
        stress: Double = 0
    ) {
        self.energy = energy
        self.sleepPressure = sleepPressure
        self.playDrive = playDrive
        self.socialDrive = socialDrive
        self.stress = stress
    }
}

public struct NearbyPetContext: Equatable, Sendable {
    public var id: String
    public var relation: PetRelation
    public var normalizedDistance: Double

    public init(
        id: String,
        relation: PetRelation,
        normalizedDistance: Double
    ) {
        self.id = id
        self.relation = relation
        self.normalizedDistance = normalizedDistance
    }
}

public struct BehaviorContext: Equatable, Sendable {
    public var userActivity: UserActivityLevel
    public var needs: PetNeeds
    public var nearbyPet: NearbyPetContext?
    public var prop: PropKind?
    public var recentActions: [BehaviorAction]

    public init(
        userActivity: UserActivityLevel,
        needs: PetNeeds = PetNeeds(),
        nearbyPet: NearbyPetContext? = nil,
        prop: PropKind? = nil,
        recentActions: [BehaviorAction] = []
    ) {
        self.userActivity = userActivity
        self.needs = needs
        self.nearbyPet = nearbyPet
        self.prop = prop
        self.recentActions = recentActions
    }
}

public struct ScoredBehavior: Equatable, Sendable {
    public var action: BehaviorAction
    public var score: Double
    public var targetPetID: String?

    public init(action: BehaviorAction, score: Double, targetPetID: String? = nil) {
        self.action = action
        self.score = score
        self.targetPetID = targetPetID
    }
}

public struct BehaviorDecision: Equatable, Sendable {
    public var action: BehaviorAction
    public var targetPetID: String?
    public var duration: TimeInterval

    public init(
        action: BehaviorAction,
        targetPetID: String? = nil,
        duration: TimeInterval
    ) {
        self.action = action
        self.targetPetID = targetPetID
        self.duration = duration
    }
}

public struct RelationshipResolver: Sendable {
    private var relationsByPair: [Pair: PetRelation]

    public init(relations: [PetRelation]) {
        relationsByPair = Dictionary(
            relations.map { (Pair(from: $0.from, to: $0.to), $0) },
            uniquingKeysWith: { _, latest in latest }
        )
    }

    public func relation(from: String, to: String) -> PetRelation {
        relationsByPair[Pair(from: from, to: to)]
            ?? PetRelation(from: from, to: to, attitude: .ignore, strength: 0)
    }

    private struct Pair: Hashable, Sendable {
        var from: String
        var to: String
    }
}

public struct BehaviorPlanner: Sendable {
    public init() {}

    public func rankedActions(
        manifest: PetManifest,
        behavior: BehaviorProfile,
        context: BehaviorContext
    ) -> [ScoredBehavior] {
        let personality = SpeciesBehaviorTemplate.resolve(
            species: manifest.species,
            lifeStage: behavior.lifeStage,
            overrides: behavior.personality
        )
        let capabilities = Set(manifest.capabilities)
        let activityMultiplier = context.userActivity == .inactive ? 1.25 : 0.62
        var scores: [ScoredBehavior] = [
            ScoredBehavior(action: .idle, score: context.userActivity == .active ? 0.9 : 0.35),
            ScoredBehavior(
                action: .walk,
                score: 0.25 + personality.activity * context.needs.energy * activityMultiplier
            ),
            ScoredBehavior(
                action: .sleep,
                score: 0.18 + personality.sleepiness * (0.45 + context.needs.sleepPressure)
            ),
            ScoredBehavior(
                action: .run,
                score: personality.activity * personality.playfulness
                    * context.needs.energy * activityMultiplier
            ),
            ScoredBehavior(
                action: .groom,
                score: manifest.species == .cat
                    ? 0.24 + personality.sleepiness * 0.35
                    : 0.12
            ),
            ScoredBehavior(
                action: .pounce,
                score: personality.playfulness * context.needs.playDrive * activityMultiplier
            ),
            ScoredBehavior(
                action: .playBow,
                score: manifest.species == .dog
                    ? personality.playfulness * context.needs.socialDrive * activityMultiplier
                    : 0.04
            ),
        ]

        addPropScores(
            to: &scores,
            prop: context.prop,
            personality: personality,
            preferences: behavior.preferences
        )
        addRelationScores(
            to: &scores,
            nearbyPet: context.nearbyPet,
            personality: personality,
            needs: context.needs
        )

        let recent = Set(context.recentActions.suffix(2))
        scores = scores.compactMap { candidate in
            if let required = candidate.action.requiredCapability,
               !capabilities.contains(required)
            {
                return nil
            }

            let actionWeight = behavior.preferences.actions[candidate.action.rawValue] ?? 1
            let repetitionPenalty = recent.contains(candidate.action) ? 0.28 : 1
            let score = candidate.score * actionWeight * repetitionPenalty
            guard score > 0 else {
                return nil
            }
            return ScoredBehavior(
                action: candidate.action,
                score: score,
                targetPetID: candidate.targetPetID
            )
        }

        return scores.sorted {
            if $0.score == $1.score {
                return $0.action.rawValue < $1.action.rawValue
            }
            return $0.score > $1.score
        }
    }

    public func choose(
        manifest: PetManifest,
        behavior: BehaviorProfile,
        context: BehaviorContext,
        entropy: Double
    ) -> BehaviorDecision {
        let ranked = rankedActions(
            manifest: manifest,
            behavior: behavior,
            context: context
        )
        guard !ranked.isEmpty else {
            return BehaviorDecision(action: .idle, duration: 4)
        }

        let total = ranked.reduce(0) { $0 + $1.score }
        var cursor = min(0.999_999, max(0, entropy)) * total
        let selected = ranked.first { candidate in
            cursor -= candidate.score
            return cursor <= 0
        } ?? ranked[ranked.count - 1]

        return BehaviorDecision(
            action: selected.action,
            targetPetID: selected.targetPetID,
            duration: duration(for: selected.action, entropy: entropy)
        )
    }

    private func addPropScores(
        to scores: inout [ScoredBehavior],
        prop: PropKind?,
        personality: ResolvedPersonality,
        preferences: BehaviorPreferences
    ) {
        guard let prop else {
            return
        }
        let preference = preferences.toys[prop.rawValue] ?? 0.5
        let base = preference * (0.35 + personality.playfulness)
        let action: BehaviorAction = switch prop {
        case .laser: .chaseLight
        case .catWand: .chaseWand
        case .frisbee: .fetch
        case .treat: .eatTreat
        }
        let motivation = prop == .treat ? personality.foodMotivation : personality.curiosity
        scores.append(ScoredBehavior(action: action, score: base * (0.5 + motivation)))
    }

    private func addRelationScores(
        to scores: inout [ScoredBehavior],
        nearbyPet: NearbyPetContext?,
        personality: ResolvedPersonality,
        needs: PetNeeds
    ) {
        guard let nearbyPet else {
            return
        }
        let proximity = 1 - min(1, max(0, nearbyPet.normalizedDistance))
        let relation = nearbyPet.relation
        let strength = relation.strength * (0.4 + proximity * 0.6)
        let target = nearbyPet.id

        switch relation.attitude {
        case .bonded:
            scores.append(
                ScoredBehavior(
                    action: .socialRest,
                    score: strength * (0.5 + personality.sociability),
                    targetPetID: target
                )
            )
        case .friendly:
            scores.append(
                ScoredBehavior(
                    action: .approach,
                    score: strength * personality.sociability * needs.socialDrive,
                    targetPetID: target
                )
            )
        case .playmate:
            scores.append(
                ScoredBehavior(
                    action: .approach,
                    score: strength * personality.playfulness * needs.playDrive,
                    targetPetID: target
                )
            )
        case .tolerate, .ignore:
            break
        case .avoid:
            scores.append(
                ScoredBehavior(
                    action: .avoid,
                    score: strength * (1 - personality.boldness),
                    targetPetID: target
                )
            )
        case .fear:
            scores.append(
                ScoredBehavior(
                    action: .flee,
                    score: strength * (1.2 - personality.boldness) * (0.5 + needs.stress),
                    targetPetID: target
                )
            )
        case .confront, .bully:
            scores.append(
                ScoredBehavior(
                    action: .confront,
                    score: strength * personality.assertiveness * (0.5 + personality.boldness),
                    targetPetID: target
                )
            )
        }
    }

    private func duration(
        for action: BehaviorAction,
        entropy: Double
    ) -> TimeInterval {
        let range: ClosedRange<Double> = switch action {
        case .idle: 2 ... 6
        case .sleep, .socialRest: 10 ... 24
        case .walk, .approach, .avoid: 3 ... 8
        case .run, .flee, .fetch, .chaseLight, .chaseWand: 2 ... 6
        case .groom: 5 ... 12
        case .swat, .pounce, .playBow, .eatTreat, .confront: 1.5 ... 4
        }
        return range.lowerBound
            + (range.upperBound - range.lowerBound) * min(1, max(0, entropy))
    }
}
