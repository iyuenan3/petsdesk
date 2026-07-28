import AppKit
import PetsDeskCore

@MainActor
final class DisplayCoordinator {
  private struct Stage {
    var screen: NSScreen
    var panel: PetStagePanel
    var view: PetStageView
  }

  private struct PetWindow {
    var panel: PetStagePanel
    var view: InteractivePetView
  }

  private weak var interactionDelegate: PetInteractionDelegate?
  private var stages: [String: Stage] = [:]
  private var petWindows: [String: PetWindow] = [:]
  private var imageAssetsByPetID: [String: PetRenderAssets] = [:]
  private var lastPetOrder: [String] = []
  private var lastLoggedOverlaps: Set<String> = []
  private let debugLayout =
    ProcessInfo.processInfo.environment["PETSDESK_DEBUG_LAYOUT"] == "1"

  init(interactionDelegate: PetInteractionDelegate) {
    self.interactionDelegate = interactionDelegate
  }

  func configureImageAssets(from pets: [LoadedPet]) {
    imageAssetsByPetID = Dictionary(
      uniqueKeysWithValues: pets.map {
        ($0.manifest.id, PetRenderAssets(pet: $0))
      }
    )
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
        setContentFrame(screen.frame, for: stage.panel)
        stages[id] = stage
      } else {
        stages[id] = makeStage(for: screen)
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
      stage.view.render(prop: prop?.displayID == id ? prop : nil)
    }

    let incomingIDs = Set(pets.map(\.id))
    for id in petWindows.keys where !incomingIDs.contains(id) {
      petWindows[id]?.panel.orderOut(nil)
      petWindows[id]?.panel.close()
      petWindows.removeValue(forKey: id)
      lastPetOrder.removeAll()
    }

    var renderedFrames: [String: NSRect] = [:]
    for (index, pet) in pets.enumerated() {
      guard let stage = stages[pet.displayID] else {
        continue
      }

      let petWindow: PetWindow
      if let existing = petWindows[pet.id] {
        petWindow = existing
      } else if let interactionDelegate {
        let created = makePetWindow(
          for: pet,
          paletteIndex: index,
          screen: stage.screen,
          interactionDelegate: interactionDelegate
        )
        petWindows[pet.id] = created
        petWindow = created
      } else {
        continue
      }

      let contentFrame = NSRect(
        x: stage.screen.frame.minX + pet.position.x - pet.size.width / 2,
        y: stage.screen.frame.minY + pet.position.y - pet.size.height / 2,
        width: pet.size.width,
        height: pet.size.height
      )
      renderedFrames[pet.id] = contentFrame
      setContentFrame(contentFrame, for: petWindow.panel)
      let viewFrame = NSRect(
        origin: .zero,
        size: contentFrame.size
      )
      if petWindow.view.frame != viewFrame {
        petWindow.view.frame = viewFrame
      }
      petWindow.view.update(
        species: pet.manifest.species,
        action: pet.action,
        presentation: pet.presentation,
        velocityX: pet.velocity.x,
        movementSpeed: hypot(pet.velocity.x, pet.velocity.y)
      )
      petWindow.view.advanceAnimation(
        at: ProcessInfo.processInfo.systemUptime
      )
    }
    reorderPetWindowsIfNeeded(pets.map(\.id))
    logOverlaps(in: renderedFrames)
  }

  func runInputSelfTest() {
    let ordered = petWindows.keys.sorted()
    guard ordered.count >= 3 else {
      print("pet-input self-test unavailable")
      return
    }

    sendSelfTestEvents(
      to: petWindows[ordered[0]],
      localPoints: [.center]
    )
    sendSelfTestEvents(
      to: petWindows[ordered[1]],
      localPoints: [.center, .left, .right, .left, .right, .center]
    )
    sendSelfTestEvents(
      to: petWindows[ordered[2]],
      localPoints: [.center, .dragRight]
    )
    print("pet-input self-test sent")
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
    for petWindow in petWindows.values {
      petWindow.panel.orderOut(nil)
      petWindow.panel.close()
    }
    petWindows.removeAll()
    lastPetOrder.removeAll()
    for stage in stages.values {
      stage.panel.orderOut(nil)
      stage.panel.close()
    }
    stages.removeAll()
  }

  func setVisible(_ visible: Bool) {
    if visible {
      for stage in stages.values {
        stage.panel.orderFrontRegardless()
      }
      for petWindow in petWindows.values {
        petWindow.panel.orderFrontRegardless()
      }
      let order = lastPetOrder
      lastPetOrder.removeAll()
      reorderPetWindowsIfNeeded(order)
    } else {
      for petWindow in petWindows.values {
        petWindow.panel.orderOut(nil)
      }
      for stage in stages.values {
        stage.panel.orderOut(nil)
      }
    }
  }

  func spaceDiagnosticSummary() -> String {
    let activePetWindows = petWindows.values.filter {
      $0.panel.isOnActiveSpace
    }.count
    let activeStages = stages.values.filter {
      $0.panel.isOnActiveSpace
    }.count
    return
      "active-stages=\(activeStages)/\(stages.count) "
      + "active-pets=\(activePetWindows)/\(petWindows.count)"
  }

  private func makeStage(for screen: NSScreen) -> Stage {
    if debugLayout {
      print("stage-frame \(Self.id(for: screen)) \(screen.frame)")
    }
    let panel = PetStagePanel(
      contentRect: screen.frame,
      styleMask: [.titled, .fullSizeContentView, .nonactivatingPanel],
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
    panel.acceptsMouseMovedEvents = true
    panel.isMovable = false
    panel.titleVisibility = .hidden
    panel.titlebarAppearsTransparent = true
    panel.titlebarSeparatorStyle = .none
    panel.standardWindowButton(.closeButton)?.isHidden = true
    panel.standardWindowButton(.miniaturizeButton)?.isHidden = true
    panel.standardWindowButton(.zoomButton)?.isHidden = true
    panel.collectionBehavior = [
      .canJoinAllSpaces,
      .stationary,
      .fullScreenAuxiliary,
      .ignoresCycle,
    ]
    panel.animationBehavior = .none

    let stageView = PetStageView()
    stageView.frame = NSRect(origin: .zero, size: screen.frame.size)
    stageView.autoresizingMask = [.width, .height]
    panel.contentView = stageView
    setContentFrame(screen.frame, for: panel)
    panel.orderFrontRegardless()

    return Stage(screen: screen, panel: panel, view: stageView)
  }

  private func makePetWindow(
    for pet: SimulatedPet,
    paletteIndex: Int,
    screen: NSScreen,
    interactionDelegate: PetInteractionDelegate
  ) -> PetWindow {
    let contentFrame = NSRect(
      x: screen.frame.minX + pet.position.x - pet.size.width / 2,
      y: screen.frame.minY + pet.position.y - pet.size.height / 2,
      width: pet.size.width,
      height: pet.size.height
    )
    let panel = PetStagePanel(
      contentRect: contentFrame,
      styleMask: [.titled, .fullSizeContentView, .nonactivatingPanel],
      backing: .buffered,
      defer: false,
      screen: screen
    )
    configurePanel(panel)
    panel.title = pet.id
    panel.ignoresMouseEvents = false
    panel.becomesKeyOnlyIfNeeded = true

    let view: InteractivePetView
    if let assets = imageAssetsByPetID[pet.id],
      let imageView = ImagePetView(
        petID: pet.id,
        species: pet.manifest.species,
        assets: assets,
        interactionDelegate: interactionDelegate
      )
    {
      view = imageView
    } else {
      view = PlaceholderPetView(
        petID: pet.id,
        species: pet.manifest.species,
        paletteIndex: paletteIndex,
        interactionDelegate: interactionDelegate
      )
    }
    view.frame = NSRect(origin: .zero, size: contentFrame.size)
    view.autoresizingMask = [.width, .height]
    panel.contentView = view
    setContentFrame(contentFrame, for: panel)
    panel.orderFrontRegardless()
    return PetWindow(panel: panel, view: view)
  }

  private func configurePanel(_ panel: PetStagePanel) {
    panel.level = .floating
    panel.isOpaque = false
    panel.backgroundColor = .clear
    panel.hasShadow = false
    panel.hidesOnDeactivate = false
    panel.isReleasedWhenClosed = false
    panel.acceptsMouseMovedEvents = true
    panel.isMovable = false
    panel.titleVisibility = .hidden
    panel.titlebarAppearsTransparent = true
    panel.titlebarSeparatorStyle = .none
    panel.standardWindowButton(.closeButton)?.isHidden = true
    panel.standardWindowButton(.miniaturizeButton)?.isHidden = true
    panel.standardWindowButton(.zoomButton)?.isHidden = true
    panel.collectionBehavior = [
      .canJoinAllSpaces,
      .stationary,
      .fullScreenAuxiliary,
      .ignoresCycle,
    ]
    panel.animationBehavior = .none
  }

  private func reorderPetWindowsIfNeeded(_ order: [String]) {
    guard order != lastPetOrder else {
      return
    }
    var previousWindowNumber: Int?
    for petID in order {
      guard let panel = petWindows[petID]?.panel else {
        continue
      }
      if let previousWindowNumber {
        panel.order(.above, relativeTo: previousWindowNumber)
      } else {
        panel.orderFrontRegardless()
      }
      previousWindowNumber = panel.windowNumber
    }
    lastPetOrder = order
  }

  private func logOverlaps(in frames: [String: NSRect]) {
    guard debugLayout else {
      return
    }
    let ids = frames.keys.sorted()
    var current: Set<String> = []
    for firstIndex in ids.indices {
      for secondIndex in ids.indices
      where secondIndex > firstIndex {
        let firstID = ids[firstIndex]
        let secondID = ids[secondIndex]
        guard
          let first = frames[firstID],
          let second = frames[secondID],
          first.intersects(second)
        else {
          continue
        }
        let key = "\(firstID)|\(secondID)"
        current.insert(key)
        if !lastLoggedOverlaps.contains(key) {
          print(
            "pet-window-overlap \(firstID) \(first) "
              + "\(secondID) \(second)"
          )
        }
      }
    }
    lastLoggedOverlaps = current
  }

  private func setContentFrame(
    _ contentFrame: NSRect,
    for panel: NSWindow
  ) {
    let frame = panel.frameRect(forContentRect: contentFrame)
    guard !approximatelyEqual(panel.frame, frame) else {
      return
    }
    panel.setFrame(frame, display: true)
  }

  private func approximatelyEqual(
    _ first: NSRect,
    _ second: NSRect,
    tolerance: CGFloat = 0.1
  ) -> Bool {
    abs(first.origin.x - second.origin.x) <= tolerance
      && abs(first.origin.y - second.origin.y) <= tolerance
      && abs(first.size.width - second.size.width) <= tolerance
      && abs(first.size.height - second.size.height) <= tolerance
  }

  private func sendSelfTestEvents(
    to petWindow: PetWindow?,
    localPoints: [SelfTestPoint]
  ) {
    guard let petWindow, !localPoints.isEmpty else {
      return
    }
    let resolved = localPoints.map {
      selfTestPoint($0, in: petWindow.view.bounds)
    }
    let startedAt = ProcessInfo.processInfo.systemUptime
    let eventInterval = 0.07
    sendMouseEvent(
      .leftMouseDown,
      at: resolved[0],
      to: petWindow.panel,
      timestamp: startedAt
    )
    for (index, point) in resolved.dropFirst().enumerated() {
      sendMouseEvent(
        .leftMouseDragged,
        at: point,
        to: petWindow.panel,
        timestamp: startedAt + Double(index + 1) * eventInterval
      )
    }
    sendMouseEvent(
      .leftMouseUp,
      at: resolved.last ?? resolved[0],
      to: petWindow.panel,
      timestamp: startedAt + Double(resolved.count) * eventInterval
    )
  }

  private func sendMouseEvent(
    _ type: NSEvent.EventType,
    at point: NSPoint,
    to panel: NSWindow,
    timestamp: TimeInterval
  ) {
    guard
      let event = NSEvent.mouseEvent(
        with: type,
        location: point,
        modifierFlags: [],
        timestamp: timestamp,
        windowNumber: panel.windowNumber,
        context: nil,
        eventNumber: 0,
        clickCount: 1,
        pressure: type == .leftMouseUp ? 0 : 1
      )
    else {
      return
    }
    panel.sendEvent(event)
  }

  private func selfTestPoint(
    _ point: SelfTestPoint,
    in bounds: NSRect
  ) -> NSPoint {
    let center = NSPoint(x: bounds.midX, y: bounds.height * 0.68)
    return switch point {
    case .center:
      center
    case .left:
      NSPoint(x: center.x - 18, y: center.y)
    case .right:
      NSPoint(x: center.x + 18, y: center.y)
    case .dragRight:
      NSPoint(x: center.x + 40, y: center.y)
    }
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

private enum SelfTestPoint {
  case center
  case left
  case right
  case dragRight
}
