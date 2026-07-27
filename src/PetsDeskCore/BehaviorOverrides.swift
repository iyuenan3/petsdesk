import Foundation

public struct HouseholdBehaviorOverrides: Codable, Equatable, Sendable {
  public var schema: Int
  public var pets: [PetBehaviorOverride]
  public var relations: [PetRelation]

  public init(
    schema: Int = 1,
    pets: [PetBehaviorOverride] = [],
    relations: [PetRelation] = []
  ) {
    self.schema = schema
    self.pets = pets
    self.relations = relations
  }
}

public struct PetBehaviorOverride: Codable, Equatable, Sendable {
  public var petId: String
  public var lifeStage: PetLifeStage?
  public var personality: PersonalityProfile?
  public var preferences: BehaviorPreferencesOverride?
  public var signatureActions: [String]?

  public init(
    petId: String,
    lifeStage: PetLifeStage? = nil,
    personality: PersonalityProfile? = nil,
    preferences: BehaviorPreferencesOverride? = nil,
    signatureActions: [String]? = nil
  ) {
    self.petId = petId
    self.lifeStage = lifeStage
    self.personality = personality
    self.preferences = preferences
    self.signatureActions = signatureActions
  }
}

public struct BehaviorPreferencesOverride: Codable, Equatable, Sendable {
  public var toys: [String: Double]?
  public var actions: [String: Double]?
  public var zones: [String]?

  public init(
    toys: [String: Double]? = nil,
    actions: [String: Double]? = nil,
    zones: [String]? = nil
  ) {
    self.toys = toys
    self.actions = actions
    self.zones = zones
  }
}

public struct BehaviorOverrideMerger: Sendable {
  public init() {}

  public func merge(
    packageProfile: BehaviorProfile,
    override: PetBehaviorOverride?
  ) -> BehaviorProfile {
    guard let override else {
      return packageProfile
    }

    return BehaviorProfile(
      schema: packageProfile.schema,
      petId: packageProfile.petId,
      lifeStage: override.lifeStage ?? packageProfile.lifeStage,
      personality: merge(
        packageProfile.personality,
        override.personality
      ),
      preferences: merge(
        packageProfile.preferences,
        override.preferences
      ),
      signatureActions: override.signatureActions
        ?? packageProfile.signatureActions
    )
  }

  public func mergeRelations(
    packageRelations: [PetRelation],
    localRelations: [PetRelation]
  ) -> [PetRelation] {
    var values = Dictionary(
      packageRelations.map { (RelationKey($0), $0) },
      uniquingKeysWith: { _, latest in latest }
    )
    for relation in localRelations {
      values[RelationKey(relation)] = relation
    }
    return values.values.sorted {
      if $0.from == $1.from {
        return $0.to < $1.to
      }
      return $0.from < $1.from
    }
  }

  public func apply(
    _ overrides: HouseholdBehaviorOverrides,
    to package: LoadedHouseholdPackage
  ) -> LoadedHouseholdPackage {
    let overridesByPet = Dictionary(
      overrides.pets.map { ($0.petId, $0) },
      uniquingKeysWith: { _, latest in latest }
    )
    return LoadedHouseholdPackage(
      rootURL: package.rootURL,
      manifest: package.manifest,
      pets: package.pets.map { pet in
        LoadedPet(
          directoryURL: pet.directoryURL,
          reference: pet.reference,
          manifest: pet.manifest,
          behavior: merge(
            packageProfile: pet.behavior,
            override: overridesByPet[pet.manifest.id]
          )
        )
      },
      relations: RelationsDocument(
        schema: package.relations.schema,
        relations: mergeRelations(
          packageRelations: package.relations.relations,
          localRelations: overrides.relations
        )
      )
    )
  }

  private func merge(
    _ package: PersonalityProfile,
    _ local: PersonalityProfile?
  ) -> PersonalityProfile {
    guard let local else {
      return package
    }
    return PersonalityProfile(
      activity: local.activity ?? package.activity,
      playfulness: local.playfulness ?? package.playfulness,
      sleepiness: local.sleepiness ?? package.sleepiness,
      sociability: local.sociability ?? package.sociability,
      humanAffinity: local.humanAffinity ?? package.humanAffinity,
      boldness: local.boldness ?? package.boldness,
      assertiveness: local.assertiveness ?? package.assertiveness,
      foodMotivation: local.foodMotivation ?? package.foodMotivation,
      curiosity: local.curiosity ?? package.curiosity
    )
  }

  private func merge(
    _ package: BehaviorPreferences,
    _ local: BehaviorPreferencesOverride?
  ) -> BehaviorPreferences {
    guard let local else {
      return package
    }
    return BehaviorPreferences(
      toys: package.toys.merging(local.toys ?? [:]) { _, new in new },
      actions: package.actions.merging(local.actions ?? [:]) { _, new in new },
      zones: local.zones ?? package.zones
    )
  }

  private struct RelationKey: Hashable, Sendable {
    var from: String
    var to: String

    init(_ relation: PetRelation) {
      from = relation.from
      to = relation.to
    }
  }
}
