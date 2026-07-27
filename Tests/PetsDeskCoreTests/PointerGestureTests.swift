import XCTest

@testable import PetsDeskCore

final class PointerGestureTests: XCTestCase {
  func testClickBecomesOnePettingResponse() {
    var gesture = PointerGestureClassifier(
      start: WorldPoint(x: 10, y: 10)
    )

    let update = gesture.end()

    XCTAssertEqual(update.intent, .petting)
    XCTAssertTrue(update.shouldEmitPetting)
    XCTAssertFalse(update.beganDragging)
  }

  func testStraightMovementBecomesDragging() {
    var gesture = PointerGestureClassifier(
      start: WorldPoint(x: 10, y: 10)
    )

    let update = gesture.move(
      to: WorldPoint(x: 40, y: 10)
    )

    XCTAssertEqual(update.intent, .dragging)
    XCTAssertTrue(update.beganDragging)
    XCTAssertFalse(update.shouldEmitPetting)
    XCTAssertFalse(gesture.end().shouldEmitPetting)
  }

  func testBackAndForthMovementBecomesPetting() {
    var gesture = PointerGestureClassifier(
      start: WorldPoint(x: 50, y: 50)
    )

    let first = gesture.move(
      to: WorldPoint(x: 32, y: 50)
    )
    let second = gesture.move(
      to: WorldPoint(x: 68, y: 50)
    )

    XCTAssertEqual(first.intent, .undecided)
    XCTAssertEqual(second.intent, .petting)
    XCTAssertTrue(second.shouldEmitPetting)
    XCTAssertFalse(second.beganDragging)
  }

  func testDraggingNeverChangesIntoPettingAfterReversal() {
    var gesture = PointerGestureClassifier(
      start: WorldPoint(x: 0, y: 0)
    )
    _ = gesture.move(to: WorldPoint(x: 30, y: 0))

    let update = gesture.move(
      to: WorldPoint(x: 0, y: 0)
    )

    XCTAssertEqual(update.intent, .dragging)
    XCTAssertFalse(update.shouldEmitPetting)
    XCTAssertFalse(update.beganDragging)
  }
}
