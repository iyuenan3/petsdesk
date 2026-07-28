import XCTest

@testable import PetsDeskCore

final class PointerGestureTests: XCTestCase {
  func testClickBecomesOnePettingResponse() {
    var gesture = PointerGestureClassifier(
      start: WorldPoint(x: 10, y: 10),
      startedAt: 0
    )

    let update = gesture.end()

    XCTAssertEqual(update.intent, .petting)
    XCTAssertTrue(update.shouldEmitPetting)
    XCTAssertFalse(update.beganDragging)
  }

  func testStraightMovementBecomesDragging() {
    var gesture = PointerGestureClassifier(
      start: WorldPoint(x: 10, y: 10),
      startedAt: 0
    )

    let update = gesture.move(
      to: WorldPoint(x: 40, y: 10),
      at: 0.05
    )

    XCTAssertEqual(update.intent, .dragging)
    XCTAssertTrue(update.beganDragging)
    XCTAssertFalse(update.shouldEmitPetting)
    XCTAssertFalse(gesture.end().shouldEmitPetting)
  }

  func testQuickDragThroughSmallMovementNeverEmitsPetting() {
    var gesture = PointerGestureClassifier(
      start: WorldPoint(x: 10, y: 10),
      startedAt: 0
    )

    let smallMove = gesture.move(
      to: WorldPoint(x: 18, y: 10),
      at: 0.05
    )
    let drag = gesture.move(
      to: WorldPoint(x: 40, y: 10),
      at: 0.10
    )

    XCTAssertEqual(smallMove.intent, .undecided)
    XCTAssertFalse(smallMove.shouldEmitPetting)
    XCTAssertEqual(drag.intent, .dragging)
    XCTAssertTrue(drag.beganDragging)
    XCTAssertFalse(drag.shouldEmitPetting)
  }

  func testBackAndForthMovementBecomesPetting() {
    var gesture = PointerGestureClassifier(
      start: WorldPoint(x: 50, y: 50),
      startedAt: 0
    )

    let first = gesture.move(
      to: WorldPoint(x: 32, y: 50),
      at: 0.10
    )
    let second = gesture.move(
      to: WorldPoint(x: 68, y: 50),
      at: 0.20
    )

    XCTAssertEqual(first.intent, .undecided)
    XCTAssertFalse(first.shouldEmitPetting)
    XCTAssertEqual(second.intent, .petting)
    XCTAssertTrue(second.shouldEmitPetting)
    XCTAssertFalse(second.beganDragging)
  }

  func testSmallBackAndForthMovementBecomesPetting() {
    var gesture = PointerGestureClassifier(
      start: WorldPoint(x: 50, y: 50),
      startedAt: 0
    )

    let first = gesture.move(
      to: WorldPoint(x: 44, y: 50),
      at: 0.10
    )
    let second = gesture.move(
      to: WorldPoint(x: 56, y: 50),
      at: 0.20
    )

    XCTAssertEqual(first.intent, .undecided)
    XCTAssertFalse(first.shouldEmitPetting)
    XCTAssertEqual(second.intent, .petting)
    XCTAssertTrue(second.shouldEmitPetting)
    XCTAssertFalse(second.beganDragging)
  }

  func testSmallStraightMovementWaitsForPettingDelay() {
    var gesture = PointerGestureClassifier(
      start: WorldPoint(x: 50, y: 50),
      startedAt: 0
    )

    let update = gesture.move(
      to: WorldPoint(x: 58, y: 50),
      at: 0.05
    )

    XCTAssertEqual(update.intent, .undecided)
    XCTAssertFalse(update.shouldEmitPetting)
    XCTAssertFalse(update.beganDragging)
  }

  func testHeldSmallOneWayMovementStaysUndecided() {
    var gesture = PointerGestureClassifier(
      start: WorldPoint(x: 50, y: 50),
      startedAt: 0
    )

    let update = gesture.move(
      to: WorldPoint(x: 58, y: 50),
      at: 0.20
    )

    XCTAssertEqual(update.intent, .undecided)
    XCTAssertFalse(update.beganDragging)
    XCTAssertFalse(update.shouldEmitPetting)
  }

  func testSlowStraightMovementStillBecomesDragging() {
    var gesture = PointerGestureClassifier(
      start: WorldPoint(x: 50, y: 50),
      startedAt: 0
    )

    let smallMove = gesture.move(
      to: WorldPoint(x: 68, y: 50),
      at: 0.25
    )
    let drag = gesture.move(
      to: WorldPoint(x: 76, y: 50),
      at: 0.35
    )

    XCTAssertEqual(smallMove.intent, .undecided)
    XCTAssertFalse(smallMove.shouldEmitPetting)
    XCTAssertEqual(drag.intent, .dragging)
    XCTAssertTrue(drag.beganDragging)
    XCTAssertFalse(drag.shouldEmitPetting)
  }

  func testDraggingNeverChangesIntoPettingAfterReversal() {
    var gesture = PointerGestureClassifier(
      start: WorldPoint(x: 0, y: 0),
      startedAt: 0
    )
    _ = gesture.move(
      to: WorldPoint(x: 30, y: 0),
      at: 0.05
    )

    let update = gesture.move(
      to: WorldPoint(x: 0, y: 0),
      at: 0.30
    )

    XCTAssertEqual(update.intent, .dragging)
    XCTAssertFalse(update.shouldEmitPetting)
    XCTAssertFalse(update.beganDragging)
  }
}
