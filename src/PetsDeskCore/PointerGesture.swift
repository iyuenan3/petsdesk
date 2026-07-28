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
  private let startedAt: TimeInterval
  private var last: WorldPoint
  private var lastPettingFeedbackPathLength: Double = 0

  public init(
    start: WorldPoint,
    startedAt: TimeInterval
  ) {
    self.start = start
    self.startedAt = startedAt
    last = start
  }

  public mutating func move(
    to point: WorldPoint,
    at time: TimeInterval
  ) -> PointerGestureUpdate {
    pathLength += distance(from: last, to: point)
    last = point
    let netDistance = distance(from: start, to: point)
    let reversalDistance = max(0, pathLength - netDistance)
    var beganDragging = false
    var shouldEmitPetting = false

    if intent == .undecided {
      if netDistance >= 24 {
        intent = .dragging
        beganDragging = true
      } else if time - startedAt >= 0.18,
        pathLength >= 6,
        reversalDistance >= 4,
        netDistance <= 20
      {
        intent = .petting
        shouldEmitPetting = true
      }
    }

    if intent == .petting,
      pathLength - lastPettingFeedbackPathLength >= 6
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
