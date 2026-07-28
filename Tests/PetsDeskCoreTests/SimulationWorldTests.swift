import XCTest

@testable import PetsDeskCore

final class SimulationWorldTests: XCTestCase {
  private let display = DisplaySpace(
    id: "main",
    size: WorldSize(width: 1_000, height: 700)
  )

  func testPlaceholderHouseholdContainsSevenCatsAndTwoDogs() {
    let pets = PlaceholderHouseholdFactory.makeNinePets(displays: [display])

    XCTAssertEqual(pets.count, 9)
    XCTAssertEqual(pets.filter { $0.manifest.species == .cat }.count, 7)
    XCTAssertEqual(pets.filter { $0.manifest.species == .dog }.count, 2)
    XCTAssertEqual(Set(pets.map(\.id)).count, 9)
  }

  func testPlaceholderPetsStartVisibleInSharedWorld() {
    let pets = PlaceholderHouseholdFactory.makeNinePets(displays: [display])
    let world = SimulationWorld(pets: pets, displays: [display])

    XCTAssertEqual(world.pets.count, 9)
    XCTAssertTrue(world.pets.allSatisfy { $0.presentation == .active })
  }

  func testDraggedPetCanBeHiddenAndRevealed() {
    let pets = PlaceholderHouseholdFactory.makeNinePets(displays: [display])
    var world = SimulationWorld(pets: pets, displays: [display])
    let petID = pets[0].id

    world.beginDragging(petID: petID)
    world.finishDragging(
      petID: petID,
      at: WorldPoint(x: 2, y: 200),
      displayID: display.id,
      hiddenAt: .left,
      now: 10
    )
    XCTAssertEqual(world.pet(petID)?.presentation, .hidden(.left))
    XCTAssertLessThanOrEqual(world.pet(petID)?.position.x ?? 0, 0)

    world.reveal(petID: petID, now: 20)
    XCTAssertEqual(world.pet(petID)?.presentation, .active)
    XCTAssertGreaterThan(world.pet(petID)?.position.x ?? 0, 0)
  }

  func testManuallyDraggedPetsUseDistinctSlotsOnSameEdge() {
    let targetDisplay = DisplaySpace(
      id: "target",
      size: WorldSize(width: 2_056, height: 1_329)
    )

    for edge in HiddenEdge.allCases {
      let pets = PlaceholderHouseholdFactory.makeNinePets(
        displays: [targetDisplay]
      )
      var world = SimulationWorld(
        pets: pets,
        displays: [targetDisplay]
      )
      let dropPoint =
        switch edge {
        case .left:
          WorldPoint(x: 0, y: 560)
        case .right:
          WorldPoint(x: targetDisplay.size.width, y: 560)
        case .bottom:
          WorldPoint(x: 220, y: 0)
        }
      let petIDs = Array(pets.prefix(3).map(\.id))
      var firstHiddenPosition: WorldPoint?

      for (ordinal, petID) in petIDs.enumerated() {
        world.beginDragging(petID: petID)
        world.finishDragging(
          petID: petID,
          at: dropPoint,
          displayID: targetDisplay.id,
          hiddenAt: edge,
          now: Double(ordinal)
        )
        if ordinal == 0 {
          firstHiddenPosition = world.pet(petID)?.position
        }
      }

      let hiddenPets = world.pets.filter {
        petIDs.contains($0.id)
      }
      XCTAssertEqual(
        world.pet(petIDs[0])?.position,
        firstHiddenPosition,
        "\(edge) 上后来加入的宠物不应挪动先到者"
      )
      XCTAssertTrue(
        hiddenPets.allSatisfy {
          $0.presentation == .hidden(edge)
        }
      )
      XCTAssertEqual(
        Set(hiddenPets.map { "\($0.position.x),\($0.position.y)" }).count,
        hiddenPets.count
      )
      var partialOverlapFound = false
      for firstIndex in hiddenPets.indices {
        for secondIndex in hiddenPets.indices
        where secondIndex > firstIndex {
          partialOverlapFound =
            partialOverlapFound
            || visibleHeadBoundsOverlap(
              hiddenPets[firstIndex],
              hiddenPets[secondIndex],
              edge: edge
            )
          XCTAssertFalse(
            coresOverlap(
              hiddenPets[firstIndex],
              hiddenPets[secondIndex]
            ),
            "\(edge) 上手动隐藏的宠物发生核心深度重叠"
          )
        }
      }
      XCTAssertTrue(
        partialOverlapFound,
        "\(edge) 上手动隐藏的宠物应允许贴贴"
      )
    }
  }

  func testManualBottomHidingPacksNinePetsWithoutCoreOverlap() {
    let targetDisplay = DisplaySpace(
      id: "target",
      size: WorldSize(width: 2_056, height: 1_329)
    )
    let pets = PlaceholderHouseholdFactory.makeNinePets(
      displays: [targetDisplay]
    )
    var world = SimulationWorld(
      pets: pets,
      displays: [targetDisplay]
    )

    for (ordinal, pet) in pets.enumerated() {
      world.beginDragging(petID: pet.id)
      world.finishDragging(
        petID: pet.id,
        at: WorldPoint(x: 220, y: 0),
        displayID: targetDisplay.id,
        hiddenAt: .bottom,
        now: Double(ordinal)
      )
    }

    XCTAssertTrue(
      world.pets.allSatisfy {
        if case .hidden = $0.presentation {
          return true
        }
        return false
      }
    )
    XCTAssertTrue(
      world.pets.allSatisfy {
        $0.presentation == .hidden(.bottom)
      }
    )
    var partialOverlapFound = false
    for firstIndex in world.pets.indices {
      for secondIndex in world.pets.indices
      where secondIndex > firstIndex {
        partialOverlapFound =
          partialOverlapFound
          || visibleHeadBoundsOverlap(
            world.pets[firstIndex],
            world.pets[secondIndex],
            edge: .bottom
          )
        XCTAssertFalse(
          coresOverlap(
            world.pets[firstIndex],
            world.pets[secondIndex]
          ),
          "Dock 两侧紧凑收纳后宠物发生核心深度重叠"
        )
      }
    }
    XCTAssertTrue(partialOverlapFound)
  }

  func testDisplayRemovalMovesPetsToRemainingDisplay() {
    let second = DisplaySpace(
      id: "second",
      size: WorldSize(width: 800, height: 600)
    )
    let pets = PlaceholderHouseholdFactory.makeNinePets(
      displays: [display, second]
    )
    var world = SimulationWorld(
      pets: pets,
      displays: [display, second]
    )

    world.updateDisplays([display])

    XCTAssertTrue(world.pets.allSatisfy { $0.displayID == display.id })
    XCTAssertTrue(
      world.pets.allSatisfy {
        $0.position.x >= $0.size.width / 2
          && $0.position.x <= display.size.width - $0.size.width / 2
      }
    )
  }

  func testDisplayAdditionPreservesExistingPetPlacement() {
    let pets = PlaceholderHouseholdFactory.makeNinePets(displays: [display])
    var world = SimulationWorld(pets: pets, displays: [display])
    let original = Dictionary(
      uniqueKeysWithValues: world.pets.map {
        ($0.id, ($0.displayID, $0.position))
      }
    )
    let second = DisplaySpace(
      id: "second",
      size: WorldSize(width: 800, height: 600)
    )

    world.updateDisplays([display, second])

    for pet in world.pets {
      XCTAssertEqual(pet.displayID, original[pet.id]?.0)
      XCTAssertEqual(pet.position, original[pet.id]?.1)
    }
  }

  func testDisplayResizeConstrainsActivePetsToNewBounds() {
    let pets = PlaceholderHouseholdFactory.makeNinePets(displays: [display])
    var world = SimulationWorld(pets: pets, displays: [display])
    let resized = DisplaySpace(
      id: display.id,
      size: WorldSize(width: 720, height: 520)
    )

    world.updateDisplays([resized])

    XCTAssertTrue(
      world.pets.allSatisfy {
        $0.position.x >= $0.size.width / 2
          && $0.position.x <= resized.size.width - $0.size.width / 2
          && $0.position.y >= $0.size.height / 2
          && $0.position.y <= resized.size.height - $0.size.height / 2
      }
    )
  }

  func testDisplayRemovalClearsPropFromDisconnectedDisplay() {
    let second = DisplaySpace(
      id: "second",
      size: WorldSize(width: 800, height: 600)
    )
    let pets = PlaceholderHouseholdFactory.makeNinePets(
      displays: [display, second]
    )
    var world = SimulationWorld(
      pets: pets,
      displays: [display, second]
    )
    world.placeProp(
      .frisbee,
      at: WorldPoint(x: 200, y: 200),
      displayID: second.id
    )

    world.updateDisplays([display])

    XCTAssertNil(world.activeProp)
  }

  func testDisplayResizePreservesHiddenEdges() {
    let pets = PlaceholderHouseholdFactory.makeNinePets(displays: [display])
    var world = SimulationWorld(pets: pets, displays: [display])
    world.hideAll()
    let originalEdges = Dictionary(
      uniqueKeysWithValues: world.pets.compactMap { pet in
        if case .hidden(let edge) = pet.presentation {
          return (pet.id, edge)
        }
        return nil
      }
    )
    let resized = DisplaySpace(
      id: display.id,
      size: WorldSize(width: 720, height: 520)
    )

    world.updateDisplays([resized])

    for pet in world.pets {
      XCTAssertEqual(pet.presentation, .hidden(originalEdges[pet.id]!))
    }
  }

  func testDisplayResizeReflowsHiddenPetsWithoutOverlap() {
    let largeDisplay = DisplaySpace(
      id: "resizable",
      size: WorldSize(width: 2_056, height: 1_329)
    )
    let pets = PlaceholderHouseholdFactory.makeNinePets(
      displays: [largeDisplay]
    )
    var world = SimulationWorld(
      pets: pets,
      displays: [largeDisplay]
    )
    for (ordinal, pet) in pets.enumerated() {
      world.beginDragging(petID: pet.id)
      world.finishDragging(
        petID: pet.id,
        at: WorldPoint(x: 0, y: 560),
        displayID: largeDisplay.id,
        hiddenAt: .left,
        now: Double(ordinal)
      )
    }
    let resized = DisplaySpace(
      id: largeDisplay.id,
      size: WorldSize(width: 1_000, height: 700)
    )

    world.updateDisplays([resized])

    XCTAssertTrue(
      world.pets.allSatisfy {
        if case .hidden = $0.presentation {
          return true
        }
        return false
      }
    )
    var partialOverlapFound = false
    for firstIndex in world.pets.indices {
      for secondIndex in world.pets.indices
      where secondIndex > firstIndex {
        if case .hidden(let edge) =
          world.pets[firstIndex].presentation,
          world.pets[secondIndex].presentation == .hidden(edge)
        {
          partialOverlapFound =
            partialOverlapFound
            || visibleHeadBoundsOverlap(
              world.pets[firstIndex],
              world.pets[secondIndex],
              edge: edge
            )
        }
        XCTAssertFalse(
          coresOverlap(
            world.pets[firstIndex],
            world.pets[secondIndex]
          ),
          "显示器缩小时隐藏宠物发生核心深度重叠"
        )
      }
    }
    XCTAssertTrue(partialOverlapFound)
  }

  func testFocusReminderReleasesOnlySelectedPets() {
    let pets = PlaceholderHouseholdFactory.makeNinePets(displays: [display])
    var world = SimulationWorld(pets: pets, displays: [display])
    world.hideAll()

    world.releaseReminder(petIDs: [pets[3].id], now: 40)

    XCTAssertEqual(world.pet(pets[3].id)?.presentation, .active)
    XCTAssertEqual(
      world.pets.filter { $0.presentation == .active }.map(\.id),
      [pets[3].id]
    )
  }

  func testHideAllAssignsDistinctEdgeSlots() {
    let pets = PlaceholderHouseholdFactory.makeNinePets(displays: [display])
    var world = SimulationWorld(pets: pets, displays: [display])

    world.hideAll()

    for edge in HiddenEdge.allCases {
      let positions = world.pets.compactMap { pet -> WorldPoint? in
        pet.presentation == .hidden(edge) ? pet.position : nil
      }
      XCTAssertEqual(Set(positions.map { "\($0.x),\($0.y)" }).count, positions.count)
    }
  }

  func testHideAllAllowsEdgeContactWithoutCoreOverlap() {
    let pets = PlaceholderHouseholdFactory.makeNinePets(displays: [display])
    var world = SimulationWorld(pets: pets, displays: [display])

    world.hideAll()

    var partialOverlapFound = false
    for edge in HiddenEdge.allCases {
      let edgePets = world.pets.filter {
        $0.presentation == .hidden(edge)
      }
      for firstIndex in edgePets.indices {
        for secondIndex in edgePets.indices where secondIndex > firstIndex {
          partialOverlapFound =
            partialOverlapFound
            || visibleHeadBoundsOverlap(
              edgePets[firstIndex],
              edgePets[secondIndex],
              edge: edge
            )
          XCTAssertFalse(
            coresOverlap(
              edgePets[firstIndex],
              edgePets[secondIndex]
            ),
            "\(edge) 上的 \(edgePets[firstIndex].id) 与 "
              + "\(edgePets[secondIndex].id) 发生核心深度重叠"
          )
        }
      }
    }
    XCTAssertTrue(partialOverlapFound)
  }

  func testAnimatedHideAllRunsPetsToEdgesWithStagger() {
    let pets = PlaceholderHouseholdFactory.makeNinePets(displays: [display])
    var world = SimulationWorld(pets: pets, displays: [display])

    world.beginHideAll(at: 10, stagger: 0.2)

    let starts = world.pets.compactMap {
      $0.movementTransition?.startsAt
    }.sorted()
    XCTAssertEqual(starts.count, 9)
    XCTAssertEqual(starts.first, 10)
    for pair in zip(starts, starts.dropFirst()) {
      XCTAssertGreaterThanOrEqual(pair.1 - pair.0, 0.2)
    }
    for step in 0...200 {
      world.tick(
        now: 10 + Double(step) * 0.1,
        deltaTime: 0.1,
        userActivity: .active
      )
    }

    XCTAssertTrue(
      world.pets.allSatisfy {
        if case .hidden = $0.presentation {
          return true
        }
        return false
      }
    )
  }

  func testAnimatedHideAllKeepsPetCoresSeparatedDuringTransition() {
    let pets = PlaceholderHouseholdFactory.makeNinePets(displays: [display])
    var world = SimulationWorld(pets: pets, displays: [display])

    world.beginHideAll(at: 10, stagger: 0.2)

    for step in 0...400 {
      let now = 10 + Double(step) * 0.05
      world.tick(
        now: now,
        deltaTime: 0.05,
        userActivity: .active
      )
      for firstIndex in world.pets.indices {
        for secondIndex in world.pets.indices
        where secondIndex > firstIndex {
          XCTAssertFalse(
            coresOverlap(
              world.pets[firstIndex],
              world.pets[secondIndex]
            ),
            "t=\(now) 时 \(world.pets[firstIndex].id) 与 "
              + "\(world.pets[secondIndex].id) 发生核心深度重叠；"
              + "first=\(world.pets[firstIndex].position), "
              + "second=\(world.pets[secondIndex].position), "
              + "presentations=\(world.pets[firstIndex].presentation),"
              + "\(world.pets[secondIndex].presentation)"
          )
        }
      }
    }
  }

  func testAnimatedHideAllKeepsPetCoresSeparatedAtTargetResolution() {
    let targetDisplay = DisplaySpace(
      id: "target",
      size: WorldSize(width: 2_056, height: 1_329)
    )
    let pets = PlaceholderHouseholdFactory.makeNinePets(
      displays: [targetDisplay]
    )
    var world = SimulationWorld(
      pets: pets,
      displays: [targetDisplay]
    )

    world.beginHideAll(at: 10)

    for step in 0...1_200 {
      let now = 10 + Double(step) / 60
      world.tick(
        now: now,
        deltaTime: 1.0 / 60.0,
        userActivity: .active
      )
      for firstIndex in world.pets.indices {
        for secondIndex in world.pets.indices
        where secondIndex > firstIndex {
          XCTAssertFalse(
            coresOverlap(
              world.pets[firstIndex],
              world.pets[secondIndex]
            ),
            "t=\(now) 时 \(world.pets[firstIndex].id) 与 "
              + "\(world.pets[secondIndex].id) 发生核心深度重叠；"
              + "first=\(world.pets[firstIndex].position), "
              + "second=\(world.pets[secondIndex].position), "
              + "presentations=\(world.pets[firstIndex].presentation),"
              + "\(world.pets[secondIndex].presentation)"
          )
        }
      }
    }

    XCTAssertTrue(
      world.pets.allSatisfy {
        if case .hidden = $0.presentation {
          return true
        }
        return false
      }
    )
  }

  func testAnimatedShowAllUsesDistinctTargets() {
    let pets = PlaceholderHouseholdFactory.makeNinePets(displays: [display])
    var world = SimulationWorld(pets: pets, displays: [display])
    world.hideAll()

    world.beginShowAll(at: 0, stagger: 0.1)
    for step in 0...100 {
      world.tick(
        now: Double(step) * 0.1,
        deltaTime: 0.1,
        userActivity: .active
      )
    }

    XCTAssertTrue(world.pets.allSatisfy { $0.presentation == .active })
    XCTAssertEqual(
      Set(world.pets.map { "\($0.position.x),\($0.position.y)" }).count,
      9
    )
  }

  func testPettingResponseInterruptsMovement() {
    let pets = PlaceholderHouseholdFactory.makeNinePets(displays: [display])
    var world = SimulationWorld(pets: pets, displays: [display])
    let petID = pets[0].id
    world.beginHideAll(at: 0)

    world.respondToPetting(petID: petID, now: 1)

    XCTAssertEqual(world.pet(petID)?.action, .pettingResponse)
    XCTAssertNil(world.pet(petID)?.movementTransition)
    XCTAssertEqual(world.pet(petID)?.velocity, WorldPoint(x: 0, y: 0))
  }

  func testTickKeepsActivePetsInsideDisplay() {
    let pets = PlaceholderHouseholdFactory.makeNinePets(displays: [display])
    var world = SimulationWorld(pets: pets, displays: [display])

    for second in 0...120 {
      world.tick(
        now: Double(second),
        deltaTime: 1,
        userActivity: .inactive
      )
    }

    XCTAssertTrue(
      world.pets.allSatisfy {
        $0.position.x >= $0.size.width / 2
          && $0.position.x <= display.size.width - $0.size.width / 2
          && $0.position.y >= $0.size.height / 2
          && $0.position.y <= display.size.height - $0.size.height / 2
      }
    )
  }

  func testFreeActivitySeparatesCoincidentPetCores() {
    var pets = Array(
      PlaceholderHouseholdFactory.makeNinePets(displays: [display])
        .prefix(2)
    )
    pets[0].position = WorldPoint(x: 500, y: 350)
    pets[1].position = WorldPoint(x: 500, y: 350)
    pets[0].decisionEndsAt = 100
    pets[1].decisionEndsAt = 100
    var world = SimulationWorld(pets: pets, displays: [display])

    world.tick(
      now: 1,
      deltaTime: 1.0 / 60.0,
      userActivity: .inactive
    )

    let separated = world.pets
    let distance = hypot(
      separated[1].position.x - separated[0].position.x,
      separated[1].position.y - separated[0].position.y
    )
    let minimumCoreDistance =
      min(separated[0].size.width, separated[0].size.height) * 0.32
      + min(separated[1].size.width, separated[1].size.height) * 0.32
    XCTAssertGreaterThanOrEqual(distance, minimumCoreDistance)
    XCTAssertTrue(framesOverlap(separated[0], separated[1]))
  }

  func testSocialContactAllowsPartialBodyOverlap() {
    var pets = Array(
      PlaceholderHouseholdFactory.makeNinePets(displays: [display])
        .prefix(2)
    )
    pets[0].position = WorldPoint(x: 470, y: 350)
    pets[1].position = WorldPoint(x: 530, y: 350)
    pets[0].action = .approach
    pets[1].action = .socialRest
    pets[0].decisionEndsAt = 100
    pets[1].decisionEndsAt = 100
    pets[0].velocity = WorldPoint(x: 0, y: 0)
    pets[1].velocity = WorldPoint(x: 0, y: 0)
    var world = SimulationWorld(pets: pets, displays: [display])

    world.tick(
      now: 1,
      deltaTime: 1.0 / 60.0,
      userActivity: .inactive
    )

    XCTAssertEqual(world.pets[0].position, pets[0].position)
    XCTAssertEqual(world.pets[1].position, pets[1].position)
    XCTAssertTrue(framesOverlap(world.pets[0], world.pets[1]))
  }

  func testWorldPlacesAndClearsPropWithinDisplay() {
    let pets = PlaceholderHouseholdFactory.makeNinePets(displays: [display])
    var world = SimulationWorld(pets: pets, displays: [display])

    world.placeProp(
      .laser,
      at: WorldPoint(x: -10, y: 900),
      displayID: display.id
    )

    XCTAssertEqual(world.activeProp?.position, WorldPoint(x: 0, y: 700))
    world.clearProp()
    XCTAssertNil(world.activeProp)
  }

  private func framesOverlap(
    _ first: SimulatedPet,
    _ second: SimulatedPet
  ) -> Bool {
    abs(first.position.x - second.position.x)
      < (first.size.width + second.size.width) / 2
      && abs(first.position.y - second.position.y)
        < (first.size.height + second.size.height) / 2
  }

  private func coresOverlap(
    _ first: SimulatedPet,
    _ second: SimulatedPet,
    scale: Double = 0.21
  ) -> Bool {
    let distance = hypot(
      second.position.x - first.position.x,
      second.position.y - first.position.y
    )
    let minimumDistance =
      min(first.size.width, first.size.height) * scale
      + min(second.size.width, second.size.height) * scale
    return distance + 0.001 < minimumDistance
  }

  private func visibleHeadBoundsOverlap(
    _ first: SimulatedPet,
    _ second: SimulatedPet,
    edge: HiddenEdge
  ) -> Bool {
    switch edge {
    case .left, .right:
      let firstHeight =
        first.size.height
        * (first.manifest.species == .cat ? 0.56 : 0.48)
      let secondHeight =
        second.size.height
        * (second.manifest.species == .cat ? 0.56 : 0.48)
      return abs(first.position.y - second.position.y)
        < (firstHeight + secondHeight) / 2
    case .bottom:
      let firstWidth = first.size.width * 0.56
      let secondWidth = second.size.width * 0.56
      return abs(first.position.x - second.position.x)
        < (firstWidth + secondWidth) / 2
    }
  }
}
