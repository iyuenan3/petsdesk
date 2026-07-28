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
        petsdesk-event-driver displays
        petsdesk-event-driver owners
        petsdesk-event-driver windows [owner-name]
        petsdesk-event-driver windows-all [owner-name]
        petsdesk-event-driver overlap-check [owner-name] [duration-seconds]
        petsdesk-event-driver body-overlap-check [owner-name] [duration-seconds]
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

struct ObservedWindow {
  var name: String
  var bounds: CGRect
}

func compactWindows(ownerName: String) -> [ObservedWindow] {
  let options: CGWindowListOption = [
    .optionOnScreenOnly,
    .excludeDesktopElements,
  ]
  let windows =
    CGWindowListCopyWindowInfo(options, kCGNullWindowID)
    as? [[String: Any]] ?? []
  return windows.compactMap { window in
    guard
      window[kCGWindowOwnerName as String] as? String == ownerName,
      let dictionary =
        window[kCGWindowBounds as String] as? NSDictionary,
      let bounds = CGRect(
        dictionaryRepresentation: dictionary
      ),
      bounds.width <= 300,
      bounds.height <= 300
    else {
      return nil
    }
    return ObservedWindow(
      name: window[kCGWindowName as String] as? String ?? "?",
      bounds: bounds
    )
  }
}

func windowDescriptions(
  options: CGWindowListOption
) -> [[String: Any]] {
  CGWindowListCopyWindowInfo(options, kCGNullWindowID)
    as? [[String: Any]] ?? []
}

func printWindows(
  ownerName: String,
  options: CGWindowListOption
) {
  for window in windowDescriptions(options: options)
  where window[kCGWindowOwnerName as String] as? String == ownerName {
    let number = window[kCGWindowNumber as String] ?? "?"
    let layer = window[kCGWindowLayer as String] ?? "?"
    let bounds = window[kCGWindowBounds as String] ?? "?"
    let alpha = window[kCGWindowAlpha as String] ?? "?"
    let name = window[kCGWindowName as String] ?? "?"
    let workspace = window["kCGWindowWorkspace"] ?? "?"
    let onScreen = window[kCGWindowIsOnscreen as String] ?? "?"
    print(
      "window=\(number) name=\(name) layer=\(layer) "
        + "alpha=\(alpha) on-screen=\(onScreen) "
        + "workspace=\(workspace) bounds=\(bounds)"
    )
  }
}

func firstOverlap(
  in windows: [ObservedWindow]
) -> (ObservedWindow, ObservedWindow)? {
  for firstIndex in windows.indices {
    for secondIndex in windows.indices
    where secondIndex > firstIndex {
      let intersection = windows[firstIndex].bounds.intersection(
        windows[secondIndex].bounds
      )
      if !intersection.isNull,
        intersection.width > 0,
        intersection.height > 0
      {
        return (windows[firstIndex], windows[secondIndex])
      }
    }
  }
  return nil
}

func firstDeepBodyOverlap(
  in windows: [ObservedWindow],
  coreScale: CGFloat = 0.24,
  roundingTolerance: CGFloat = 3
) -> (
  first: ObservedWindow,
  second: ObservedWindow,
  centerDistance: CGFloat,
  minimumDistance: CGFloat
)? {
  for firstIndex in windows.indices {
    for secondIndex in windows.indices
    where secondIndex > firstIndex {
      let first = windows[firstIndex]
      let second = windows[secondIndex]
      let centerDistance = hypot(
        second.bounds.midX - first.bounds.midX,
        second.bounds.midY - first.bounds.midY
      )
      let minimumDistance =
        min(first.bounds.width, first.bounds.height) * coreScale
        + min(second.bounds.width, second.bounds.height) * coreScale
      if centerDistance + roundingTolerance < minimumDistance {
        return (
          first,
          second,
          centerDistance,
          minimumDistance
        )
      }
    }
  }
  return nil
}

do {
  let arguments = Array(CommandLine.arguments.dropFirst())
  guard let command = arguments.first else {
    throw DriverError.usage
  }

  switch command {
  case "status" where arguments.count == 1:
    print("post-event-access=\(CGPreflightPostEventAccess())")
  case "displays" where arguments.count == 1:
    let key = NSDeviceDescriptionKey("NSScreenNumber")
    for (index, screen) in NSScreen.screens.enumerated() {
      let id = (screen.deviceDescription[key] as? NSNumber)?.stringValue ?? "?"
      print(
        "display=\(index) id=\(id) main=\(screen == NSScreen.main) "
          + "frame=\(screen.frame) visible=\(screen.visibleFrame) "
          + "scale=\(screen.backingScaleFactor)"
      )
    }
  case "owners" where arguments.count == 1:
    let windows = windowDescriptions(
      options: [.optionOnScreenOnly, .excludeDesktopElements]
    )
    let counts = Dictionary(
      grouping: windows.compactMap {
        $0[kCGWindowOwnerName as String] as? String
      },
      by: { $0 }
    ).mapValues(\.count)
    for (owner, count) in counts.sorted(by: { $0.key < $1.key }) {
      print("owner=\(owner) windows=\(count)")
    }
  case "windows" where arguments.count == 1 || arguments.count == 2:
    let ownerName =
      arguments.count == 2
      ? arguments[1]
      : "petsdesk"
    printWindows(
      ownerName: ownerName,
      options: [.optionOnScreenOnly, .excludeDesktopElements]
    )
  case "windows-all" where arguments.count == 1 || arguments.count == 2:
    let ownerName =
      arguments.count == 2
      ? arguments[1]
      : "petsdesk"
    printWindows(
      ownerName: ownerName,
      options: [.optionAll, .excludeDesktopElements]
    )
  case "overlap-check" where (1...3).contains(arguments.count):
    let ownerName =
      arguments.count >= 2
      ? arguments[1]
      : "petsdesk"
    let duration =
      arguments.count == 3
      ? try number(arguments[2])
      : 10
    let deadline = Date().addingTimeInterval(max(0.1, duration))
    var sampleCount = 0
    var minimumWindowCount = Int.max
    var maximumWindowCount = 0
    while Date() < deadline {
      let windows = compactWindows(ownerName: ownerName)
      sampleCount += 1
      minimumWindowCount = min(minimumWindowCount, windows.count)
      maximumWindowCount = max(maximumWindowCount, windows.count)
      if let overlap = firstOverlap(in: windows) {
        print(
          "overlap=true sample=\(sampleCount) "
            + "first=\(overlap.0.name):\(overlap.0.bounds) "
            + "second=\(overlap.1.name):\(overlap.1.bounds)"
        )
        exit(3)
      }
      usleep(20_000)
    }
    print(
      "overlap=false samples=\(sampleCount) "
        + "min-windows=\(minimumWindowCount) "
        + "max-windows=\(maximumWindowCount)"
    )
  case "body-overlap-check" where (1...3).contains(arguments.count):
    let ownerName =
      arguments.count >= 2
      ? arguments[1]
      : "petsdesk"
    let duration =
      arguments.count == 3
      ? try number(arguments[2])
      : 15
    let deadline = Date().addingTimeInterval(duration)
    var sampleCount = 0
    var minimumWindowCount = Int.max
    var maximumWindowCount = 0
    while Date() < deadline {
      let windows = compactWindows(ownerName: ownerName)
      sampleCount += 1
      minimumWindowCount = min(minimumWindowCount, windows.count)
      maximumWindowCount = max(maximumWindowCount, windows.count)
      if let overlap = firstDeepBodyOverlap(in: windows) {
        print(
          "body-overlap=true sample=\(sampleCount) "
            + "first=\(overlap.first.name):\(overlap.first.bounds) "
            + "second=\(overlap.second.name):\(overlap.second.bounds) "
            + "distance=\(String(format: "%.2f", overlap.centerDistance)) "
            + "minimum=\(String(format: "%.2f", overlap.minimumDistance))"
        )
        exit(4)
      }
      usleep(20_000)
    }
    print(
      "body-overlap=false samples=\(sampleCount) "
        + "min-windows=\(minimumWindowCount) "
        + "max-windows=\(maximumWindowCount)"
    )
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
