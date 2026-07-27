import Foundation

public enum PetSpecies: String, Codable, CaseIterable, Sendable {
  case cat
  case dog
}

public enum PetLifeStage: String, Codable, CaseIterable, Sendable {
  case juvenile
  case young
  case adult
  case senior
}

public enum DefaultFacing: String, Codable, CaseIterable, Sendable {
  case left
  case right
}

public enum PetCapability: String, Codable, CaseIterable, Sendable {
  case walk
  case sleep
  case held
  case fall
  case land
  case edgePeek = "edge-peek"
  case pettingResponse = "petting-response"
  case run
  case groom
  case swat
  case pounce
  case playBow = "play-bow"
  case fetch
  case chaseLight = "chase-light"
  case chaseWand = "chase-wand"
  case eatTreat = "eat-treat"
}

public enum RelationAttitude: String, Codable, CaseIterable, Sendable {
  case bonded
  case friendly
  case playmate
  case tolerate
  case ignore
  case avoid
  case fear
  case confront
  case bully
}

public struct HouseholdManifest: Codable, Equatable, Sendable {
  public var schema: Int
  public var id: String
  public var name: String
  public var pets: [PetReference]
  public var defaults: HouseholdDefaults?

  public init(
    schema: Int,
    id: String,
    name: String,
    pets: [PetReference],
    defaults: HouseholdDefaults? = nil
  ) {
    self.schema = schema
    self.id = id
    self.name = name
    self.pets = pets
    self.defaults = defaults
  }
}

public struct PetReference: Codable, Equatable, Sendable {
  public var id: String
  public var path: String

  public init(id: String, path: String) {
    self.id = id
    self.path = path
  }
}

public struct HouseholdDefaults: Codable, Equatable, Sendable {
  public var userInactiveDelaySeconds: Double?

  public init(userInactiveDelaySeconds: Double? = nil) {
    self.userInactiveDelaySeconds = userInactiveDelaySeconds
  }
}

public struct PetManifest: Codable, Equatable, Sendable {
  public var schema: Int
  public var id: String
  public var name: String
  public var species: PetSpecies
  public var art: PetArt
  public var capabilities: [PetCapability]
  public var animations: [String: AnimationDefinition]
  public var layers: [String: LayerDefinition]?

  public init(
    schema: Int,
    id: String,
    name: String,
    species: PetSpecies,
    art: PetArt,
    capabilities: [PetCapability],
    animations: [String: AnimationDefinition],
    layers: [String: LayerDefinition]? = nil
  ) {
    self.schema = schema
    self.id = id
    self.name = name
    self.species = species
    self.art = art
    self.capabilities = capabilities
    self.animations = animations
    self.layers = layers
  }
}

public struct PetArt: Codable, Equatable, Sendable {
  public var style: String
  public var canvas: [Double]
  public var baseHeight: Double
  public var feetAnchor: [Double]
  public var defaultFacing: DefaultFacing

  public init(
    style: String,
    canvas: [Double],
    baseHeight: Double,
    feetAnchor: [Double],
    defaultFacing: DefaultFacing
  ) {
    self.style = style
    self.canvas = canvas
    self.baseHeight = baseHeight
    self.feetAnchor = feetAnchor
    self.defaultFacing = defaultFacing
  }
}

public struct AnimationDefinition: Codable, Equatable, Sendable {
  public var frames: [String]
  public var fps: Double?
  public var loop: Bool
  public var speed: Double?

  public init(
    frames: [String],
    fps: Double? = nil,
    loop: Bool,
    speed: Double? = nil
  ) {
    self.frames = frames
    self.fps = fps
    self.loop = loop
    self.speed = speed
  }
}

public struct LayerDefinition: Codable, Equatable, Sendable {
  public var src: String?
  public var pivot: [Double]?
  public var open: String?
  public var closed: String?

  public init(
    src: String? = nil,
    pivot: [Double]? = nil,
    open: String? = nil,
    closed: String? = nil
  ) {
    self.src = src
    self.pivot = pivot
    self.open = open
    self.closed = closed
  }

  public init(from decoder: Decoder) throws {
    if let value = try? decoder.singleValueContainer().decode(String.self) {
      src = value
      pivot = nil
      open = nil
      closed = nil
      return
    }

    let container = try decoder.container(keyedBy: CodingKeys.self)
    src = try container.decodeIfPresent(String.self, forKey: .src)
    pivot = try container.decodeIfPresent([Double].self, forKey: .pivot)
    open = try container.decodeIfPresent(String.self, forKey: .open)
    closed = try container.decodeIfPresent(String.self, forKey: .closed)
  }

  public func encode(to encoder: Encoder) throws {
    if let src, pivot == nil, open == nil, closed == nil {
      var container = encoder.singleValueContainer()
      try container.encode(src)
      return
    }

    var container = encoder.container(keyedBy: CodingKeys.self)
    try container.encodeIfPresent(src, forKey: .src)
    try container.encodeIfPresent(pivot, forKey: .pivot)
    try container.encodeIfPresent(open, forKey: .open)
    try container.encodeIfPresent(closed, forKey: .closed)
  }

  private enum CodingKeys: String, CodingKey {
    case src
    case pivot
    case open
    case closed
  }
}

public struct BehaviorProfile: Codable, Equatable, Sendable {
  public var schema: Int
  public var petId: String
  public var lifeStage: PetLifeStage
  public var personality: PersonalityProfile
  public var preferences: BehaviorPreferences
  public var signatureActions: [String]

  public init(
    schema: Int,
    petId: String,
    lifeStage: PetLifeStage,
    personality: PersonalityProfile,
    preferences: BehaviorPreferences,
    signatureActions: [String]
  ) {
    self.schema = schema
    self.petId = petId
    self.lifeStage = lifeStage
    self.personality = personality
    self.preferences = preferences
    self.signatureActions = signatureActions
  }
}

public struct PersonalityProfile: Codable, Equatable, Sendable {
  public var activity: Double?
  public var playfulness: Double?
  public var sleepiness: Double?
  public var sociability: Double?
  public var humanAffinity: Double?
  public var boldness: Double?
  public var assertiveness: Double?
  public var foodMotivation: Double?
  public var curiosity: Double?

  public init(
    activity: Double? = nil,
    playfulness: Double? = nil,
    sleepiness: Double? = nil,
    sociability: Double? = nil,
    humanAffinity: Double? = nil,
    boldness: Double? = nil,
    assertiveness: Double? = nil,
    foodMotivation: Double? = nil,
    curiosity: Double? = nil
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

  public var namedValues: [(name: String, value: Double?)] {
    [
      ("activity", activity),
      ("playfulness", playfulness),
      ("sleepiness", sleepiness),
      ("sociability", sociability),
      ("humanAffinity", humanAffinity),
      ("boldness", boldness),
      ("assertiveness", assertiveness),
      ("foodMotivation", foodMotivation),
      ("curiosity", curiosity),
    ]
  }
}

public struct BehaviorPreferences: Codable, Equatable, Sendable {
  public var toys: [String: Double]
  public var actions: [String: Double]
  public var zones: [String]

  public init(
    toys: [String: Double] = [:],
    actions: [String: Double] = [:],
    zones: [String] = []
  ) {
    self.toys = toys
    self.actions = actions
    self.zones = zones
  }
}

public struct RelationsDocument: Codable, Equatable, Sendable {
  public var schema: Int
  public var relations: [PetRelation]

  public init(schema: Int, relations: [PetRelation]) {
    self.schema = schema
    self.relations = relations
  }
}

public struct PetRelation: Codable, Equatable, Hashable, Sendable {
  public var from: String
  public var to: String
  public var attitude: RelationAttitude
  public var strength: Double

  public init(
    from: String,
    to: String,
    attitude: RelationAttitude,
    strength: Double
  ) {
    self.from = from
    self.to = to
    self.attitude = attitude
    self.strength = strength
  }
}

public struct LoadedPet: Equatable, Sendable {
  public var directoryURL: URL
  public var reference: PetReference?
  public var manifest: PetManifest
  public var behavior: BehaviorProfile

  public init(
    directoryURL: URL,
    reference: PetReference? = nil,
    manifest: PetManifest,
    behavior: BehaviorProfile
  ) {
    self.directoryURL = directoryURL
    self.reference = reference
    self.manifest = manifest
    self.behavior = behavior
  }
}

public struct RejectedPet: Equatable, Sendable {
  public var reference: PetReference
  public var reason: String

  public init(reference: PetReference, reason: String) {
    self.reference = reference
    self.reason = reason
  }
}

public struct HouseholdPackageImportResult: Equatable, Sendable {
  public var package: LoadedHouseholdPackage
  public var rejectedPets: [RejectedPet]

  public init(
    package: LoadedHouseholdPackage,
    rejectedPets: [RejectedPet]
  ) {
    self.package = package
    self.rejectedPets = rejectedPets
  }
}

public struct LoadedHouseholdPackage: Equatable, Sendable {
  public var rootURL: URL
  public var manifest: HouseholdManifest
  public var pets: [LoadedPet]
  public var relations: RelationsDocument

  public init(
    rootURL: URL,
    manifest: HouseholdManifest,
    pets: [LoadedPet],
    relations: RelationsDocument
  ) {
    self.rootURL = rootURL
    self.manifest = manifest
    self.pets = pets
    self.relations = relations
  }
}
