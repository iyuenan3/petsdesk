import XCTest

@testable import PetsDeskCore

final class FocusSessionTests: XCTestCase {
  private let schedule = FocusSchedule(
    firstReminderDelay: 40,
    recurringReminderInterval: 20,
    maximumJitter: 0,
    maximumParticipants: 9
  )

  func testHideAllStartsFocusAndShowAllStopsIt() {
    var coordinator = PetModeCoordinator(
      petIDs: ["a", "b", "c"],
      schedule: schedule
    )

    coordinator.hideAll(at: 10)
    XCTAssertTrue(coordinator.focusSession.isActive)
    XCTAssertEqual(coordinator.focusSession.startedAt, 10)
    XCTAssertTrue(coordinator.allPetsHidden)

    coordinator.showAll()
    XCTAssertFalse(coordinator.focusSession.isActive)
    XCTAssertTrue(coordinator.hiddenPetIDs.isEmpty)
  }

  func testHidingLastPetStartsFocusOnlyOnTransition() {
    var coordinator = PetModeCoordinator(
      petIDs: ["a", "b"],
      schedule: schedule
    )

    coordinator.hide("a", at: 5)
    XCTAssertFalse(coordinator.focusSession.isActive)

    coordinator.hide("b", at: 9)
    XCTAssertEqual(coordinator.focusSession.startedAt, 9)

    coordinator.hide("a", at: 20)
    XCTAssertEqual(coordinator.focusSession.startedAt, 9)
  }

  func testReminderParticipationIncreasesUntilPetCount() {
    var session = FocusSession(schedule: schedule)
    let pets = ["a", "b", "c"]
    session.start(at: 0)

    XCTAssertTrue(session.remindersDue(at: 39, orderedPetIDs: pets).isEmpty)

    let first = session.remindersDue(at: 40, orderedPetIDs: pets)
    XCTAssertEqual(first.map(\.petIDs.count), [1])

    let nextTwo = session.remindersDue(at: 80, orderedPetIDs: pets)
    XCTAssertEqual(nextTwo.map(\.petIDs.count), [2, 3])

    let capped = session.remindersDue(at: 100, orderedPetIDs: pets)
    XCTAssertEqual(capped.map(\.petIDs.count), [3])
  }

  func testRevealingReminderPetDoesNotStopFocus() {
    var coordinator = PetModeCoordinator(
      petIDs: ["a", "b"],
      schedule: schedule
    )
    coordinator.hideAll(at: 0)

    let reminder = coordinator.remindersDue(at: 40)
    coordinator.reveal(reminder[0].petIDs[0])

    XCTAssertTrue(coordinator.focusSession.isActive)
    XCTAssertFalse(coordinator.allPetsHidden)
  }

  func testUserActivityPolicyUsesConfigurableThreshold() {
    let policy = UserActivityPolicy(inactivityDelaySeconds: 5)

    XCTAssertEqual(policy.level(forIdleSeconds: 4.99), .active)
    XCTAssertEqual(policy.level(forIdleSeconds: 5), .inactive)
  }

  func testPausedTimeDoesNotAdvanceFocusReminder() {
    var session = FocusSession(schedule: schedule)
    session.start(at: 0)
    session.pause(at: 20)

    XCTAssertTrue(
      session.remindersDue(at: 100, orderedPetIDs: ["a"]).isEmpty
    )

    session.resume(at: 100)
    XCTAssertEqual(session.startedAt, 80)
    XCTAssertTrue(
      session.remindersDue(at: 119, orderedPetIDs: ["a"]).isEmpty
    )
    XCTAssertEqual(
      session.remindersDue(at: 120, orderedPetIDs: ["a"]).count,
      1
    )
  }
}
