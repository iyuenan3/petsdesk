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

  func testHideAllKeepsFullPetBoundsSeparatedOnEachEdge() {
    let pets = PlaceholderHouseholdFactory.makeNinePets(displays: [display])
    var world = SimulationWorld(pets: pets, displays: [display])

    world.hideAll()

    for edge in HiddenEdge.allCases {
      let edgePets = world.pets.filter {
        $0.presentation == .hidden(edge)
      }
      for firstIndex in edgePets.indices {
        for secondIndex in edgePets.indices where secondIndex > firstIndex {
          XCTAssertFalse(
            framesOverlap(edgePets[firstIndex], edgePets[secondIndex]),
            "\(edge) 上的 \(edgePets[firstIndex].id) 与 \(edgePets[secondIndex].id) 发生重叠"
          )
        }
      }
    }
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

  func testAnimatedHideAllKeepsPetBoundsSeparatedDuringTransition() {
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
            framesOverlap(
              world.pets[firstIndex],
              world.pets[secondIndex]
            ),
            "t=\(now) 时 \(world.pets[firstIndex].id) 与 "
              + "\(world.pets[secondIndex].id) 发生重叠"
          )
        }
      }
    }
  }

  func testAnimatedHideAllKeepsPetBoundsSeparatedAtTargetResolution() {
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
            framesOverlap(
              world.pets[firstIndex],
              world.pets[secondIndex]
            ),
            "t=\(now) 时 \(world.pets[firstIndex].id) 与 "
              + "\(world.pets[secondIndex].id) 发生重叠"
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
}
