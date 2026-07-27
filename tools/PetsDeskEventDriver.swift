import AppKit
import CoreGraphics
import Foundation

enum DriverError: Error, CustomStringConvertible {
  case usage
  case invalidNumber(String)
  case eventCreation

  var description: String {
    switch self {
    case .usage:
      """
      用法：
        petsdesk-event-driver status
        petsdesk-event-driver windows [owner-name]
        petsdesk-event-driver target x y
        petsdesk-event-driver move x y
        petsdesk-event-driver click x y
        petsdesk-event-driver click-pid pid x y
        petsdesk-event-driver drag fromX fromY toX toY
        petsdesk-event-driver drag-pid pid fromX fromY toX toY
        petsdesk-event-driver rub centerX centerY
        petsdesk-event-driver rub-pid pid centerX centerY
      坐标使用 Core Graphics 的屏幕坐标，原点位于主屏幕左上角。
      """
    case .invalidNumber(let value):
      "不是有效坐标：\(value)"
    case .eventCreation:
      "无法创建鼠标事件"
    }
  }
}

func number(_ value: String) throws -> Double {
  guard let parsed = Double(value) else {
    throw DriverError.invalidNumber(value)
  }
  return parsed
}

func point(_ x: String, _ y: String) throws -> CGPoint {
  CGPoint(x: try number(x), y: try number(y))
}

func event(
  _ type: CGEventType,
  at point: CGPoint,
  button: CGMouseButton = .left
) throws -> CGEvent {
  guard
    let event = CGEvent(
      mouseEventSource: CGEventSource(stateID: .hidSystemState),
      mouseType: type,
      mouseCursorPosition: point,
      mouseButton: button
    )
  else {
    throw DriverError.eventCreation
  }
  return event
}

func send(_ event: CGEvent, to processID: pid_t?) {
  if let processID {
    event.postToPid(processID)
  } else {
    event.post(tap: .cghidEventTap)
  }
}

func move(to point: CGPoint, processID: pid_t? = nil) throws {
  CGWarpMouseCursorPosition(point)
  send(try event(.mouseMoved, at: point), to: processID)
  usleep(120_000)
}

func click(at point: CGPoint, processID: pid_t? = nil) throws {
  try move(to: point, processID: processID)
  send(try event(.leftMouseDown, at: point), to: processID)
  usleep(80_000)
  send(try event(.leftMouseUp, at: point), to: processID)
}

func drag(
  from start: CGPoint,
  to end: CGPoint,
  processID: pid_t? = nil
) throws {
  try move(to: start, processID: processID)
  send(try event(.leftMouseDown, at: start), to: processID)
  for step in 1...24 {
    let progress = CGFloat(step) / 24
    let current = CGPoint(
      x: start.x + (end.x - start.x) * progress,
      y: start.y + (end.y - start.y) * progress
    )
    send(try event(.leftMouseDragged, at: current), to: processID)
    usleep(16_000)
  }
  send(try event(.leftMouseUp, at: end), to: processID)
}

func rub(around center: CGPoint, processID: pid_t? = nil) throws {
  let left = CGPoint(x: center.x - 18, y: center.y)
  let right = CGPoint(x: center.x + 18, y: center.y)
  try move(to: center, processID: processID)
  send(try event(.leftMouseDown, at: center), to: processID)
  for destination in [left, right, left, right, center] {
    send(try event(.leftMouseDragged, at: destination), to: processID)
    usleep(90_000)
  }
  send(try event(.leftMouseUp, at: center), to: processID)
}

do {
  let arguments = Array(CommandLine.arguments.dropFirst())
  guard let command = arguments.first else {
    throw DriverError.usage
  }

  switch command {
  case "status" where arguments.count == 1:
    print("post-event-access=\(CGPreflightPostEventAccess())")
  case "windows" where arguments.count == 1 || arguments.count == 2:
    let ownerName =
      arguments.count == 2
      ? arguments[1]
      : "petsdesk"
    let options: CGWindowListOption = [
      .optionOnScreenOnly,
      .excludeDesktopElements,
    ]
    let windows =
      CGWindowListCopyWindowInfo(options, kCGNullWindowID)
      as? [[String: Any]] ?? []
    for window in windows
    where window[kCGWindowOwnerName as String] as? String == ownerName {
      let number = window[kCGWindowNumber as String] ?? "?"
      let layer = window[kCGWindowLayer as String] ?? "?"
      let bounds = window[kCGWindowBounds as String] ?? "?"
      let alpha = window[kCGWindowAlpha as String] ?? "?"
      print("window=\(number) layer=\(layer) alpha=\(alpha) bounds=\(bounds)")
    }
  case "target" where arguments.count == 3:
    let location = try point(arguments[1], arguments[2])
    let candidates = [0, -1, Int.max].map {
      NSWindow.windowNumber(
        at: location,
        belowWindowWithWindowNumber: $0
      )
    }
    let windowNumber = candidates.first { $0 > 0 } ?? 0
    let descriptions =
      CGWindowListCopyWindowInfo(
        [.optionIncludingWindow],
        CGWindowID(windowNumber)
      ) as? [[String: Any]] ?? []
    let owner = descriptions.first?[kCGWindowOwnerName as String] ?? "?"
    let bounds = descriptions.first?[kCGWindowBounds as String] ?? "?"
    print(
      "target=\(windowNumber) candidates=\(candidates) owner=\(owner) bounds=\(bounds)"
    )
  case "move" where arguments.count == 3:
    try move(to: point(arguments[1], arguments[2]))
  case "click" where arguments.count == 3:
    try click(at: point(arguments[1], arguments[2]))
  case "click-pid" where arguments.count == 4:
    try click(
      at: point(arguments[2], arguments[3]),
      processID: pid_t(try number(arguments[1]))
    )
  case "drag" where arguments.count == 5:
    try drag(
      from: point(arguments[1], arguments[2]),
      to: point(arguments[3], arguments[4])
    )
  case "drag-pid" where arguments.count == 6:
    try drag(
      from: point(arguments[2], arguments[3]),
      to: point(arguments[4], arguments[5]),
      processID: pid_t(try number(arguments[1]))
    )
  case "rub" where arguments.count == 3:
    try rub(around: point(arguments[1], arguments[2]))
  case "rub-pid" where arguments.count == 4:
    try rub(
      around: point(arguments[2], arguments[3]),
      processID: pid_t(try number(arguments[1]))
    )
  default:
    throw DriverError.usage
  }
} catch {
  FileHandle.standardError.write(Data("\(error)\n".utf8))
  exit(2)
}
