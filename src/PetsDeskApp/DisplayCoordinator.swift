import AppKit
import PetsDeskCore

@MainActor
final class DisplayCoordinator {
  private struct Stage {
    var screen: NSScreen
    var panel: PetStagePanel
    var view: PetStageView
  }

  private weak var interactionDelegate: PetInteractionDelegate?
  private var stages: [String: Stage] = [:]

  init(interactionDelegate: PetInteractionDelegate) {
    self.interactionDelegate = interactionDelegate
  }

  func reconcileScreens() -> [DisplaySpace] {
    let screensByID = Dictionary(
      uniqueKeysWithValues: NSScreen.screens.map {
        (Self.id(for: $0), $0)
      }
    )

    for (id, stage) in stages where screensByID[id] == nil {
      stage.panel.orderOut(nil)
      stage.panel.close()
      stages.removeValue(forKey: id)
    }

    for (id, screen) in screensByID {
      if var stage = stages[id] {
        stage.screen = screen
        stage.panel.setFrame(screen.frame, display: true)
        stages[id] = stage
      } else if let interactionDelegate {
        stages[id] = makeStage(
          for: screen,
          interactionDelegate: interactionDelegate
        )
      }
    }

    return
      screensByID
      .sorted { $0.key < $1.key }
      .map { id, screen in
        DisplaySpace(
          id: id,
          size: WorldSize(
            width: screen.frame.width,
            height: screen.frame.height
          )
        )
      }
  }

  func render(_ pets: [SimulatedPet], prop: WorldProp?) {
    for (id, stage) in stages {
      stage.view.render(
        pets.filter { $0.displayID == id },
        prop: prop?.displayID == id ? prop : nil
      )
    }
  }

  func updateMouseRouting(at screenPoint: NSPoint) {
    for stage in stages.values {
      guard stage.panel.frame.contains(screenPoint) else {
        stage.panel.ignoresMouseEvents = true
        continue
      }
      let windowPoint = stage.panel.convertPoint(fromScreen: screenPoint)
      let viewPoint = stage.view.convert(windowPoint, from: nil)
      stage.panel.ignoresMouseEvents = stage.view.visiblePet(at: viewPoint) == nil
    }
  }

  func location(
    for screenPoint: NSPoint
  ) -> (displayID: String, localPoint: WorldPoint)? {
    let matched =
      stages.first { _, stage in
        stage.screen.frame.contains(screenPoint)
      }
      ?? stages.min { lhs, rhs in
        distance(from: screenPoint, to: lhs.value.screen.frame)
          < distance(from: screenPoint, to: rhs.value.screen.frame)
      }
    guard let (id, stage) = matched else {
      return nil
    }

    return (
      id,
      WorldPoint(
        x: screenPoint.x - stage.screen.frame.minX,
        y: screenPoint.y - stage.screen.frame.minY
      )
    )
  }

  func hiddenEdge(
    for localPoint: WorldPoint,
    displayID: String,
    threshold: Double = 64
  ) -> HiddenEdge? {
    guard let stage = stages[displayID] else {
      return nil
    }
    let width = stage.screen.frame.width
    if localPoint.x <= threshold {
      return .left
    }
    if localPoint.x >= width - threshold {
      return .right
    }

    let isDockSide =
      localPoint.x <= width * 0.24
      || localPoint.x >= width * 0.76
    if localPoint.y <= threshold && isDockSide {
      return .bottom
    }
    return nil
  }

  func stop() {
    for stage in stages.values {
      stage.panel.orderOut(nil)
      stage.panel.close()
    }
    stages.removeAll()
  }

  func setVisible(_ visible: Bool) {
    for stage in stages.values {
      if visible {
        stage.panel.orderFrontRegardless()
      } else {
        stage.panel.orderOut(nil)
      }
    }
  }

  private func makeStage(
    for screen: NSScreen,
    interactionDelegate: PetInteractionDelegate
  ) -> Stage {
    let panel = PetStagePanel(
      contentRect: screen.frame,
      styleMask: [.borderless, .nonactivatingPanel],
      backing: .buffered,
      defer: false,
      screen: screen
    )
    panel.level = .floating
    panel.isOpaque = false
    panel.backgroundColor = .clear
    panel.hasShadow = false
    panel.hidesOnDeactivate = false
    panel.isReleasedWhenClosed = false
    panel.ignoresMouseEvents = true
    panel.collectionBehavior = [
      .canJoinAllSpaces,
      .stationary,
      .fullScreenAuxiliary,
      .ignoresCycle,
    ]
    panel.animationBehavior = .none

    let stageView = PetStageView(
      interactionDelegate: interactionDelegate
    )
    stageView.frame = NSRect(origin: .zero, size: screen.frame.size)
    stageView.autoresizingMask = [.width, .height]
    panel.contentView = stageView
    panel.orderFrontRegardless()

    return Stage(screen: screen, panel: panel, view: stageView)
  }

  private static func id(for screen: NSScreen) -> String {
    let key = NSDeviceDescriptionKey("NSScreenNumber")
    if let number = screen.deviceDescription[key] as? NSNumber {
      return number.stringValue
    }
    return "\(screen.frame.origin.x),\(screen.frame.origin.y)"
  }

  private func distance(from point: NSPoint, to rect: NSRect) -> CGFloat {
    let x = max(rect.minX, min(point.x, rect.maxX))
    let y = max(rect.minY, min(point.y, rect.maxY))
    return hypot(point.x - x, point.y - y)
  }
}
