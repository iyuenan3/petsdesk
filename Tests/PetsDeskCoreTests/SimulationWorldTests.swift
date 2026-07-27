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
}
