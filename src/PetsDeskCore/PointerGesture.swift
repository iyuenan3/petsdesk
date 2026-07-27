import Foundation

public enum PointerGestureIntent: Equatable, Sendable {
  case undecided
  case dragging
  case petting
}

public struct PointerGestureUpdate: Equatable, Sendable {
  public var intent: PointerGestureIntent
  public var beganDragging: Bool
  public var shouldEmitPetting: Bool

  public init(
    intent: PointerGestureIntent,
    beganDragging: Bool = false,
    shouldEmitPetting: Bool = false
  ) {
    self.intent = intent
    self.beganDragging = beganDragging
    self.shouldEmitPetting = shouldEmitPetting
  }
}

public struct PointerGestureClassifier: Sendable {
  public private(set) var intent: PointerGestureIntent = .undecided
  public private(set) var pathLength: Double = 0

  private let start: WorldPoint
  private var last: WorldPoint
  private var lastPettingFeedbackPathLength: Double = 0

  public init(start: WorldPoint) {
    self.start = start
    last = start
  }

  public mutating func move(
    to point: WorldPoint
  ) -> PointerGestureUpdate {
    pathLength += distance(from: last, to: point)
    last = point
    let netDistance = distance(from: start, to: point)
    var beganDragging = false
    var shouldEmitPetting = false

    if intent == .undecided {
      if pathLength >= 30, netDistance <= 18 {
        intent = .petting
        shouldEmitPetting = true
      } else if netDistance >= 24 {
        intent = .dragging
        beganDragging = true
      }
    }

    if intent == .petting,
      pathLength - lastPettingFeedbackPathLength >= 14
    {
      shouldEmitPetting = true
    }
    if shouldEmitPetting {
      lastPettingFeedbackPathLength = pathLength
    }

    return PointerGestureUpdate(
      intent: intent,
      beganDragging: beganDragging,
      shouldEmitPetting: shouldEmitPetting
    )
  }

  public mutating func end() -> PointerGestureUpdate {
    let shouldEmitPetting = intent != .dragging
    if shouldEmitPetting {
      intent = .petting
      lastPettingFeedbackPathLength = pathLength
    }
    return PointerGestureUpdate(
      intent: intent,
      shouldEmitPetting: shouldEmitPetting
    )
  }

  private func distance(
    from first: WorldPoint,
    to second: WorldPoint
  ) -> Double {
    hypot(second.x - first.x, second.y - first.y)
  }
}
