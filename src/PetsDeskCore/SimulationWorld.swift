import Foundation

public struct WorldPoint: Codable, Equatable, Sendable {
  public var x: Double
  public var y: Double

  public init(x: Double, y: Double) {
    self.x = x
    self.y = y
  }
}

public struct WorldSize: Codable, Equatable, Sendable {
  public var width: Double
  public var height: Double

  public init(width: Double, height: Double) {
    self.width = width
    self.height = height
  }
}

public struct DisplaySpace: Equatable, Sendable {
  public var id: String
  public var size: WorldSize

  public init(id: String, size: WorldSize) {
    self.id = id
    self.size = size
  }
}

public enum HiddenEdge: String, Codable, CaseIterable, Sendable {
  case left
  case right
  case bottom
}

public enum PetPresentation: Equatable, Sendable {
  case active
  case dragging
  case hidden(HiddenEdge)
}

public struct WorldProp: Equatable, Sendable {
  public var kind: PropKind
  public var displayID: String
  public var position: WorldPoint

  public init(
    kind: PropKind,
    displayID: String,
    position: WorldPoint
  ) {
    self.kind = kind
    self.displayID = displayID
    self.position = position
  }
}

public struct SimulatedPet: Equatable, Sendable {
  public var manifest: PetManifest
  public var behavior: BehaviorProfile
  public var displayID: String
  public var position: WorldPoint
  public var size: WorldSize
  public var presentation: PetPresentation
  public var action: BehaviorAction
  public var velocity: WorldPoint
  public var decisionEndsAt: TimeInterval
  public var recentActions: [BehaviorAction]
  public var entropyState: UInt64

  public init(
    manifest: PetManifest,
    behavior: BehaviorProfile,
    displayID: String,
    position: WorldPoint,
    size: WorldSize,
    presentation: PetPresentation = .active,
    action: BehaviorAction = .idle,
    velocity: WorldPoint = WorldPoint(x: 0, y: 0),
    decisionEndsAt: TimeInterval = 0,
    recentActions: [BehaviorAction] = [],
    entropyState: UInt64 = 1
  ) {
    self.manifest = manifest
    self.behavior = behavior
    self.displayID = displayID
    self.position = position
    self.size = size
    self.presentation = presentation
    self.action = action
    self.velocity = velocity
    self.decisionEndsAt = decisionEndsAt
    self.recentActions = recentActions
    self.entropyState = entropyState == 0 ? 1 : entropyState
  }

  public var id: String {
    manifest.id
  }
}

public struct SimulationWorld: Sendable {
  public private(set) var pets: [SimulatedPet]
  public private(set) var displays: [DisplaySpace]
  public private(set) var activeProp: WorldProp?
  public var relationshipResolver: RelationshipResolver
  public var behaviorPlanner: BehaviorPlanner

  public init(
    pets: [SimulatedPet],
    displays: [DisplaySpace],
    relations: [PetRelation] = [],
    activeProp: WorldProp? = nil,
    behaviorPlanner: BehaviorPlanner = BehaviorPlanner()
  ) {
    self.pets = pets
    self.displays = displays
    self.activeProp = activeProp
    relationshipResolver = RelationshipResolver(relations: relations)
    self.behaviorPlanner = behaviorPlanner
    reconcileDisplays(displays)
  }

  public var petIDs: [String] {
    pets.map(\.id)
  }

  public mutating func updateDisplays(_ newDisplays: [DisplaySpace]) {
    displays = newDisplays
    reconcileDisplays(newDisplays)
    if let activeProp,
      !newDisplays.contains(where: { $0.id == activeProp.displayID })
    {
      self.activeProp = nil
    }
  }

  public mutating func placeProp(
    _ kind: PropKind,
    at position: WorldPoint,
    displayID: String
  ) {
    guard let display = displays.first(where: { $0.id == displayID }) else {
      return
    }
    activeProp = WorldProp(
      kind: kind,
      displayID: displayID,
      position: WorldPoint(
        x: min(display.size.width, max(0, position.x)),
        y: min(display.size.height, max(0, position.y))
      )
    )
  }

  public mutating func clearProp() {
    activeProp = nil
  }

  public mutating func tick(
    now: TimeInterval,
    deltaTime: TimeInterval,
    userActivity: UserActivityLevel
  ) {
    guard deltaTime > 0 else {
      return
    }

    for index in pets.indices {
      guard pets[index].presentation == .active,
        let display = displays.first(where: { $0.id == pets[index].displayID })
      else {
        continue
      }

      if now >= pets[index].decisionEndsAt {
        chooseNextAction(for: index, now: now, userActivity: userActivity)
      }
      advancePet(at: index, by: deltaTime, inside: display)
    }
  }

  public mutating func beginDragging(petID: String) {
    guard let index = index(of: petID) else {
      return
    }
    pets[index].presentation = .dragging
    pets[index].action = .idle
    pets[index].velocity = WorldPoint(x: 0, y: 0)
  }

  public mutating func drag(
    petID: String,
    to position: WorldPoint,
    displayID: String
  ) {
    guard let index = index(of: petID),
      let display = displays.first(where: { $0.id == displayID })
    else {
      return
    }
    pets[index].displayID = displayID
    pets[index].position = constrainedPosition(
      position,
      petSize: pets[index].size,
      display: display
    )
  }

  public mutating func finishDragging(
    petID: String,
    at position: WorldPoint,
    displayID: String,
    hiddenAt edge: HiddenEdge?,
    now: TimeInterval
  ) {
    drag(petID: petID, to: position, displayID: displayID)
    guard let index = index(of: petID),
      let display = displays.first(where: { $0.id == displayID })
    else {
      return
    }

    if let edge {
      hidePet(at: index, edge: edge, display: display)
    } else {
      pets[index].presentation = .active
      pets[index].decisionEndsAt = now
    }
  }

  public mutating func hide(
    petID: String,
    at edge: HiddenEdge
  ) {
    guard let index = index(of: petID),
      let display = displays.first(where: { $0.id == pets[index].displayID })
    else {
      return
    }
    hidePet(at: index, edge: edge, display: display)
  }

  public mutating func hideAll() {
    var edgeCounts: [String: [HiddenEdge: Int]] = [:]
    for index in pets.indices {
      guard let display = displays.first(where: { $0.id == pets[index].displayID }) else {
        continue
      }
      let edge: HiddenEdge =
        switch index % 3 {
        case 0: .left
        case 1: .right
        default: .bottom
        }
      hidePet(at: index, edge: edge, display: display)
      let count = edgeCounts[display.id, default: [:]][edge, default: 0]
      edgeCounts[display.id, default: [:]][edge] = count + 1
      arrangeHiddenPet(
        at: index,
        edge: edge,
        slot: count,
        display: display
      )
    }
  }

  public mutating func reveal(petID: String, now: TimeInterval) {
    guard let index = index(of: petID),
      let display = displays.first(where: { $0.id == pets[index].displayID })
    else {
      return
    }
    pets[index].presentation = .active
    pets[index].position = WorldPoint(
      x: min(
        display.size.width - pets[index].size.width / 2,
        max(pets[index].size.width / 2, display.size.width / 2)
      ),
      y: min(
        display.size.height - pets[index].size.height / 2,
        max(pets[index].size.height / 2, display.size.height * 0.35)
      )
    )
    pets[index].decisionEndsAt = now
  }

  public mutating func showAll(now: TimeInterval) {
    for petID in petIDs {
      reveal(petID: petID, now: now)
    }
  }

  public mutating func releaseReminder(
    petIDs: [String],
    now: TimeInterval
  ) {
    for petID in petIDs {
      reveal(petID: petID, now: now)
    }
  }

  public func pet(_ id: String) -> SimulatedPet? {
    pets.first { $0.id == id }
  }

  private mutating func chooseNextAction(
    for index: Int,
    now: TimeInterval,
    userActivity: UserActivityLevel
  ) {
    let nearby = nearbyContext(for: index)
    let entropy = Self.nextEntropy(for: &pets[index])
    let context = BehaviorContext(
      userActivity: userActivity,
      needs: needs(for: pets[index], now: now),
      nearbyPet: nearby,
      prop: activeProp?.displayID == pets[index].displayID
        ? activeProp?.kind
        : nil,
      recentActions: pets[index].recentActions
    )
    let decision = behaviorPlanner.choose(
      manifest: pets[index].manifest,
      behavior: pets[index].behavior,
      context: context,
      entropy: entropy
    )
    pets[index].action = decision.action
    pets[index].decisionEndsAt = now + decision.duration
    pets[index].recentActions.append(decision.action)
    pets[index].recentActions = Array(pets[index].recentActions.suffix(4))
    pets[index].velocity = velocity(
      for: decision.action,
      pet: pets[index],
      targetPetID: decision.targetPetID,
      entropy: entropy
    )
  }

  private func nearbyContext(for index: Int) -> NearbyPetContext? {
    let source = pets[index]
    let candidates = pets.filter {
      $0.id != source.id
        && $0.displayID == source.displayID
        && $0.presentation == .active
    }
    guard
      let nearest = candidates.min(by: {
        squaredDistance(from: source.position, to: $0.position)
          < squaredDistance(from: source.position, to: $1.position)
      })
    else {
      return nil
    }

    let displayWidth = displays.first { $0.id == source.displayID }?.size.width ?? 1
    let distance = sqrt(squaredDistance(from: source.position, to: nearest.position))
    return NearbyPetContext(
      id: nearest.id,
      relation: relationshipResolver.relation(from: source.id, to: nearest.id),
      normalizedDistance: min(1, distance / max(1, displayWidth))
    )
  }

  private func needs(for pet: SimulatedPet, now: TimeInterval) -> PetNeeds {
    let phase = (now + Double(pet.entropyState % 97)) / 120
    return PetNeeds(
      energy: 0.55 + sin(phase) * 0.2,
      sleepPressure: 0.45 - sin(phase) * 0.2,
      playDrive: 0.5 + cos(phase * 1.7) * 0.18,
      socialDrive: 0.45 + sin(phase * 0.8) * 0.15,
      stress: 0.08
    )
  }

  private func velocity(
    for action: BehaviorAction,
    pet sourcePet: SimulatedPet,
    targetPetID: String?,
    entropy: Double
  ) -> WorldPoint {
    let speed: Double =
      switch action {
      case .run, .flee, .fetch, .chaseLight, .chaseWand:
        115
      case .walk, .approach, .avoid, .confront, .eatTreat:
        48
      default:
        0
      }
    guard speed > 0 else {
      return WorldPoint(x: 0, y: 0)
    }

    if let targetPetID, let target = pet(targetPetID) {
      let deltaX = target.position.x - sourcePet.position.x
      let deltaY = target.position.y - sourcePet.position.y
      let magnitude = max(1, sqrt(deltaX * deltaX + deltaY * deltaY))
      let direction: Double =
        switch action {
        case .avoid, .flee: -1
        default: 1
        }
      return WorldPoint(
        x: deltaX / magnitude * speed * direction,
        y: deltaY / magnitude * speed * direction
      )
    }

    if let activeProp,
      activeProp.displayID == sourcePet.displayID,
      [
        BehaviorAction.fetch,
        .chaseLight,
        .chaseWand,
        .eatTreat,
      ].contains(action)
    {
      let deltaX = activeProp.position.x - sourcePet.position.x
      let deltaY = activeProp.position.y - sourcePet.position.y
      let magnitude = max(1, sqrt(deltaX * deltaX + deltaY * deltaY))
      return WorldPoint(
        x: deltaX / magnitude * speed,
        y: deltaY / magnitude * speed
      )
    }

    let angle = entropy * .pi * 2
    return WorldPoint(
      x: cos(angle) * speed,
      y: sin(angle) * speed * 0.35
    )
  }

  private mutating func advancePet(
    at index: Int,
    by deltaTime: TimeInterval,
    inside display: DisplaySpace
  ) {
    var next = WorldPoint(
      x: pets[index].position.x + pets[index].velocity.x * deltaTime,
      y: pets[index].position.y + pets[index].velocity.y * deltaTime
    )
    let halfWidth = pets[index].size.width / 2
    let halfHeight = pets[index].size.height / 2

    if next.x < halfWidth || next.x > display.size.width - halfWidth {
      pets[index].velocity.x *= -1
      next.x = min(
        display.size.width - halfWidth,
        max(halfWidth, next.x)
      )
    }
    if next.y < halfHeight || next.y > display.size.height - halfHeight {
      pets[index].velocity.y *= -1
      next.y = min(
        display.size.height - halfHeight,
        max(halfHeight, next.y)
      )
    }
    pets[index].position = next
  }

  private mutating func reconcileDisplays(_ newDisplays: [DisplaySpace]) {
    guard let fallback = newDisplays.first else {
      return
    }
    for index in pets.indices {
      let display = newDisplays.first { $0.id == pets[index].displayID } ?? fallback
      pets[index].displayID = display.id
      pets[index].position = constrainedPosition(
        pets[index].position,
        petSize: pets[index].size,
        display: display
      )
      if case .hidden(let edge) = pets[index].presentation {
        hidePet(at: index, edge: edge, display: display)
      }
    }
  }

  private mutating func hidePet(
    at index: Int,
    edge: HiddenEdge,
    display: DisplaySpace
  ) {
    let pet = pets[index]
    let visibleAmount: Double =
      switch edge {
      case .left, .right:
        pet.size.width / 2
      case .bottom:
        min(28, pet.size.height * 0.24)
      }
    pets[index].presentation = .hidden(edge)
    pets[index].action = .idle
    pets[index].velocity = WorldPoint(x: 0, y: 0)

    switch edge {
    case .left:
      pets[index].position.x = -pet.size.width / 2 + visibleAmount
      pets[index].position.y = min(
        display.size.height - pet.size.height / 2,
        max(pet.size.height / 2, pet.position.y)
      )
    case .right:
      pets[index].position.x = display.size.width + pet.size.width / 2 - visibleAmount
      pets[index].position.y = min(
        display.size.height - pet.size.height / 2,
        max(pet.size.height / 2, pet.position.y)
      )
    case .bottom:
      pets[index].position.x = min(
        display.size.width - pet.size.width / 2,
        max(pet.size.width / 2, pet.position.x)
      )
      pets[index].position.y = -pet.size.height / 2 + visibleAmount
    }
  }

  private mutating func arrangeHiddenPet(
    at index: Int,
    edge: HiddenEdge,
    slot: Int,
    display: DisplaySpace
  ) {
    let pet = pets[index]
    switch edge {
    case .left, .right:
      let spacing = min(72, pet.size.height * 0.62)
      pets[index].position.y = min(
        display.size.height - pet.size.height / 2,
        pet.size.height / 2 + Double(slot) * spacing
      )
    case .bottom:
      let pairIndex = slot / 2
      let inset = pet.size.width / 2 + 20 + Double(pairIndex) * 68
      pets[index].position.x =
        slot.isMultiple(of: 2)
        ? min(display.size.width / 2, inset)
        : max(display.size.width / 2, display.size.width - inset)
    }
  }

  private func constrainedPosition(
    _ position: WorldPoint,
    petSize: WorldSize,
    display: DisplaySpace
  ) -> WorldPoint {
    WorldPoint(
      x: min(
        display.size.width - petSize.width / 2,
        max(petSize.width / 2, position.x)
      ),
      y: min(
        display.size.height - petSize.height / 2,
        max(petSize.height / 2, position.y)
      )
    )
  }

  private func index(of petID: String) -> Int? {
    pets.firstIndex { $0.id == petID }
  }

  private func squaredDistance(
    from lhs: WorldPoint,
    to rhs: WorldPoint
  ) -> Double {
    let x = lhs.x - rhs.x
    let y = lhs.y - rhs.y
    return x * x + y * y
  }

  private static func nextEntropy(for pet: inout SimulatedPet) -> Double {
    pet.entropyState =
      pet.entropyState
      &* 6_364_136_223_846_793_005
      &+ 1_442_695_040_888_963_407
    return Double(pet.entropyState >> 11) / Double(UInt64.max >> 11)
  }
}

public enum PlaceholderHouseholdFactory {
  public static func makeNinePets(
    displays: [DisplaySpace]
  ) -> [SimulatedPet] {
    guard !displays.isEmpty else {
      return []
    }

    return (0..<9).map { index in
      let species: PetSpecies = index < 7 ? .cat : .dog
      let speciesNumber = species == .cat ? index + 1 : index - 6
      let id = String(
        format: "placeholder-%@-%02d",
        species.rawValue,
        speciesNumber
      )
      let display = displays[index % displays.count]
      let size = WorldSize(
        width: species == .cat ? 104 : 118,
        height: species == .cat ? 104 : 112
      )
      let column = Double((index / displays.count) % 5)
      let row = Double((index / displays.count) / 5)
      let position = WorldPoint(
        x: min(
          display.size.width - size.width / 2,
          80 + column * 145
        ),
        y: min(
          display.size.height - size.height / 2,
          95 + row * 135
        )
      )
      let capabilities: [PetCapability] =
        if species == .cat {
          [
            .walk, .sleep, .held, .fall, .land,
            .edgePeek, .pettingResponse, .run, .groom,
            .swat, .pounce, .chaseLight, .chaseWand, .eatTreat,
          ]
        } else {
          [
            .walk, .sleep, .held, .fall, .land,
            .edgePeek, .pettingResponse, .run, .playBow,
            .fetch, .chaseLight, .eatTreat,
          ]
        }
      let manifest = PetManifest(
        schema: PetsDeskCore.supportedPetSchema,
        id: id,
        name: species == .cat
          ? "占位猫 \(speciesNumber)"
          : "占位狗 \(speciesNumber)",
        species: species,
        art: PetArt(
          style: "vector-placeholder",
          canvas: [size.width, size.height],
          baseHeight: size.height,
          feetAnchor: [size.width / 2, size.height - 4],
          defaultFacing: .right
        ),
        capabilities: capabilities,
        animations: [:]
      )
      let behavior = BehaviorProfile(
        schema: PetsDeskCore.supportedBehaviorSchema,
        petId: id,
        lifeStage: .adult,
        personality: PersonalityProfile(),
        preferences: BehaviorPreferences(),
        signatureActions: []
      )

      return SimulatedPet(
        manifest: manifest,
        behavior: behavior,
        displayID: display.id,
        position: position,
        size: size,
        entropyState: UInt64(index + 1) * 7_919
      )
    }
  }
}

public enum HouseholdSimulationFactory {
  public static func makePets(
    from package: LoadedHouseholdPackage,
    displays: [DisplaySpace]
  ) -> [SimulatedPet] {
    guard !displays.isEmpty else {
      return []
    }

    return package.pets.enumerated().map { index, loadedPet in
      let display = displays[index % displays.count]
      let canvas = loadedPet.manifest.art.canvas
      let canvasWidth = canvas.first ?? loadedPet.manifest.art.baseHeight
      let canvasHeight =
        canvas.count > 1
        ? canvas[1]
        : loadedPet.manifest.art.baseHeight
      let height = loadedPet.manifest.art.baseHeight
      let width = height * canvasWidth / max(1, canvasHeight)
      let size = WorldSize(width: width, height: height)
      let column = Double((index / displays.count) % 5)
      let row = Double((index / displays.count) / 5)

      return SimulatedPet(
        manifest: loadedPet.manifest,
        behavior: loadedPet.behavior,
        displayID: display.id,
        position: WorldPoint(
          x: min(display.size.width - width / 2, 80 + column * 145),
          y: min(display.size.height - height / 2, 95 + row * 135)
        ),
        size: size,
        entropyState: UInt64(index + 1) * 104_729
      )
    }
  }
}
