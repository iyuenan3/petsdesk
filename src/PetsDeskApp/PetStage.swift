import AppKit
import PetsDeskCore

@MainActor
protocol PetInteractionDelegate: AnyObject {
  func didBeginDragging(petID: String)
  func didDrag(petID: String, centerInScreen: NSPoint)
  func didFinishDragging(petID: String, centerInScreen: NSPoint)
  func didPet(petID: String)
}

final class PetStagePanel: NSPanel {
  override var canBecomeKey: Bool { true }
  override var canBecomeMain: Bool { false }

  override func constrainFrameRect(
    _ frameRect: NSRect,
    to screen: NSScreen?
  ) -> NSRect {
    frameRect
  }
}

@MainActor
final class PetStageView: NSView {
  private var propView: PropMarkerView?
  private var lastProp: WorldProp?

  override var isFlipped: Bool { false }

  init() {
    super.init(frame: .zero)
    wantsLayer = true
    layer?.backgroundColor = NSColor.clear.cgColor
  }

  @available(*, unavailable)
  required init?(coder: NSCoder) {
    fatalError("init(coder:) is not supported")
  }

  func render(prop: WorldProp?) {
    guard prop != lastProp else {
      return
    }
    lastProp = prop
    if let prop {
      let view: PropMarkerView
      if let existing = propView {
        view = existing
      } else {
        view = PropMarkerView()
        propView = view
        addSubview(view)
      }
      view.kind = prop.kind
      view.frame = NSRect(
        x: prop.position.x - 16,
        y: prop.position.y - 16,
        width: 32,
        height: 32
      )
      view.isHidden = false
      view.needsDisplay = true
    } else {
      propView?.isHidden = true
    }
  }
}

@MainActor
final class PropMarkerView: NSView {
  var kind: PropKind = .laser

  override func hitTest(_ point: NSPoint) -> NSView? {
    nil
  }

  override func draw(_ dirtyRect: NSRect) {
    super.draw(dirtyRect)
    let color: NSColor
    let symbol: String
    switch kind {
    case .laser:
      color = .systemRed
      symbol = "•"
    case .catWand:
      color = .systemPurple
      symbol = "✦"
    case .frisbee:
      color = .systemBlue
      symbol = "◉"
    case .treat:
      color = .systemOrange
      symbol = "◆"
    }

    color.withAlphaComponent(0.28).setFill()
    NSBezierPath(ovalIn: bounds.insetBy(dx: 3, dy: 3)).fill()
    let attributes: [NSAttributedString.Key: Any] = [
      .font: NSFont.systemFont(ofSize: 20, weight: .bold),
      .foregroundColor: color,
    ]
    let size = symbol.size(withAttributes: attributes)
    symbol.draw(
      at: NSPoint(
        x: bounds.midX - size.width / 2,
        y: bounds.midY - size.height / 2
      ),
      withAttributes: attributes
    )
  }
}

@MainActor
class InteractivePetView: NSView {
  let petID: String
  private weak var interactionDelegate: PetInteractionDelegate?
  private(set) var species: PetSpecies
  private(set) var action: BehaviorAction = .idle
  private(set) var presentation: PetPresentation = .active
  private(set) var velocityX: Double = 0
  private(set) var movementSpeed: Double = 0
  private var centerOffsetInScreen: NSPoint = .zero
  private var pointerGesture: PointerGestureClassifier?
  private var pettingFlashUntil: TimeInterval = 0
  private let debugInput =
    ProcessInfo.processInfo.environment["PETSDESK_DEBUG_INPUT"] == "1"

  override var isFlipped: Bool { false }
  override var needsPanelToBecomeKey: Bool { false }

  init(
    petID: String,
    species: PetSpecies,
    interactionDelegate: PetInteractionDelegate?
  ) {
    self.petID = petID
    self.species = species
    self.interactionDelegate = interactionDelegate
    super.init(frame: .zero)
    wantsLayer = true
    layer?.backgroundColor = NSColor.clear.cgColor
  }

  @available(*, unavailable)
  required init?(coder: NSCoder) {
    fatalError("init(coder:) is not supported")
  }

  override func acceptsFirstMouse(for event: NSEvent?) -> Bool {
    true
  }

  override func hitTest(_ point: NSPoint) -> NSView? {
    containsVisiblePixel(point) ? self : nil
  }

  func containsVisiblePixel(_ point: NSPoint) -> Bool {
    bounds.contains(point)
  }

  func update(
    species: PetSpecies,
    action: BehaviorAction,
    presentation: PetPresentation,
    velocityX: Double,
    movementSpeed: Double
  ) {
    let appearanceChanged =
      self.species != species
      || self.action != action
      || self.presentation != presentation
    let velocityChanged =
      self.velocityX != velocityX
      || self.movementSpeed != movementSpeed
    self.species = species
    self.action = action
    self.presentation = presentation
    self.velocityX = velocityX
    self.movementSpeed = movementSpeed
    if appearanceChanged {
      appearanceDidChange()
    }
    if velocityChanged {
      velocityDidChange()
    }
  }

  var isPettingFeedbackActive: Bool {
    ProcessInfo.processInfo.systemUptime < pettingFlashUntil
  }

  func appearanceDidChange() {
    needsDisplay = true
  }

  func velocityDidChange() {}

  func advanceAnimation(at time: TimeInterval) {}

  override func mouseDown(with event: NSEvent) {
    if debugInput {
      print("pet-input down \(petID)")
    }
    guard let window else {
      return
    }
    let mouseInScreen = window.convertPoint(toScreen: event.locationInWindow)
    let centerInWindow =
      superview?.convert(
        NSPoint(x: frame.midX, y: frame.midY),
        to: nil
      ) ?? NSPoint(x: frame.midX, y: frame.midY)
    let centerInScreen = window.convertPoint(toScreen: centerInWindow)
    centerOffsetInScreen = NSPoint(
      x: mouseInScreen.x - centerInScreen.x,
      y: mouseInScreen.y - centerInScreen.y
    )
    pointerGesture = PointerGestureClassifier(
      start: WorldPoint(x: mouseInScreen.x, y: mouseInScreen.y),
      startedAt: event.timestamp
    )
  }

  override func mouseDragged(with event: NSEvent) {
    if debugInput {
      print("pet-input dragged \(petID)")
    }
    guard let window else {
      return
    }
    let mouse = window.convertPoint(toScreen: event.locationInWindow)
    guard var gesture = pointerGesture else {
      return
    }
    let update = gesture.move(
      to: WorldPoint(x: mouse.x, y: mouse.y),
      at: event.timestamp
    )
    pointerGesture = gesture
    if update.beganDragging {
      interactionDelegate?.didBeginDragging(petID: petID)
    }
    if update.shouldEmitPetting {
      emitPettingFeedback()
    }

    switch update.intent {
    case .undecided:
      break
    case .petting:
      break
    case .dragging:
      interactionDelegate?.didDrag(
        petID: petID,
        centerInScreen: NSPoint(
          x: mouse.x - centerOffsetInScreen.x,
          y: mouse.y - centerOffsetInScreen.y
        )
      )
    }
  }

  override func mouseUp(with event: NSEvent) {
    if debugInput {
      print("pet-input up \(petID)")
    }
    guard let window else {
      return
    }
    let mouse = window.convertPoint(toScreen: event.locationInWindow)
    let center = NSPoint(
      x: mouse.x - centerOffsetInScreen.x,
      y: mouse.y - centerOffsetInScreen.y
    )
    guard var gesture = pointerGesture else {
      return
    }
    let update = gesture.end()
    pointerGesture = nil
    switch update.intent {
    case .dragging:
      interactionDelegate?.didFinishDragging(
        petID: petID,
        centerInScreen: center
      )
    case .petting:
      if update.shouldEmitPetting {
        emitPettingFeedback()
      }
    case .undecided:
      break
    }
  }

  private func emitPettingFeedback() {
    let flashUntil = ProcessInfo.processInfo.systemUptime + 0.45
    pettingFlashUntil = flashUntil
    interactionDelegate?.didPet(petID: petID)
    appearanceDidChange()
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.46) {
      [weak self] in
      guard let self, self.pettingFlashUntil == flashUntil else {
        return
      }
      self.appearanceDidChange()
    }
  }
}

@MainActor
final class PlaceholderPetView: InteractivePetView {
  private let paletteIndex: Int

  init(
    petID: String,
    species: PetSpecies,
    paletteIndex: Int,
    interactionDelegate: PetInteractionDelegate?
  ) {
    self.paletteIndex = paletteIndex
    super.init(
      petID: petID,
      species: species,
      interactionDelegate: interactionDelegate
    )
  }

  @available(*, unavailable)
  required init?(coder: NSCoder) {
    fatalError("init(coder:) is not supported")
  }

  override func containsVisiblePixel(_ point: NSPoint) -> Bool {
    guard bounds.contains(point) else {
      return false
    }
    return bodyPath().contains(point)
      || headPath().contains(point)
      || leftEarPath().contains(point)
      || rightEarPath().contains(point)
  }

  override func draw(_ dirtyRect: NSRect) {
    super.draw(dirtyRect)
    NSGraphicsContext.current?.imageInterpolation = .none

    let palette = Self.palettes[paletteIndex % Self.palettes.count]
    let isPetting = isPettingFeedbackActive
    let bodyColor = isPetting ? palette.highlight : palette.body

    bodyColor.setFill()
    bodyPath().fill()

    palette.head.setFill()
    headPath().fill()
    leftEarPath().fill()
    rightEarPath().fill()

    drawFace()
    drawActionBadge()
  }

  private func bodyPath() -> NSBezierPath {
    if case .hidden = presentation {
      return NSBezierPath()
    }
    let width = bounds.width
    let height = bounds.height
    return NSBezierPath(
      ovalIn: NSRect(
        x: width * 0.16,
        y: height * 0.08,
        width: width * 0.68,
        height: height * 0.56
      )
    )
  }

  private func headPath() -> NSBezierPath {
    let width = bounds.width
    let height = bounds.height
    return NSBezierPath(
      ovalIn: NSRect(
        x: width * 0.22,
        y: height * 0.43,
        width: width * 0.56,
        height: height * 0.48
      )
    )
  }

  private func leftEarPath() -> NSBezierPath {
    earPath(left: true)
  }

  private func rightEarPath() -> NSBezierPath {
    earPath(left: false)
  }

  private func earPath(left: Bool) -> NSBezierPath {
    let width = bounds.width
    let height = bounds.height
    let centerX = left ? width * 0.34 : width * 0.66
    let halfWidth = species == .cat ? width * 0.11 : width * 0.14
    let bottom = height * 0.76
    let top = species == .cat ? height * 0.99 : height * 0.91
    let path = NSBezierPath()
    path.move(to: NSPoint(x: centerX - halfWidth, y: bottom))
    path.line(to: NSPoint(x: centerX, y: top))
    path.line(to: NSPoint(x: centerX + halfWidth, y: bottom))
    path.close()
    return path
  }

  private func drawFace() {
    let width = bounds.width
    let height = bounds.height
    NSColor(calibratedWhite: 0.12, alpha: 0.9).setFill()

    let eyeSize = max(3, width * 0.045)
    for x in [width * 0.41, width * 0.59] {
      NSBezierPath(
        ovalIn: NSRect(
          x: x - eyeSize / 2,
          y: height * 0.65,
          width: eyeSize,
          height: eyeSize
        )
      ).fill()
    }

    let nose = NSBezierPath()
    nose.move(to: NSPoint(x: width * 0.47, y: height * 0.57))
    nose.line(to: NSPoint(x: width * 0.53, y: height * 0.57))
    nose.line(to: NSPoint(x: width * 0.50, y: height * 0.53))
    nose.close()
    nose.fill()
  }

  private func drawActionBadge() {
    let symbol: String =
      switch action {
      case .sleep, .socialRest: "z"
      case .run, .flee: "»"
      case .groom: "·"
      case .playBow, .pounce, .chaseLight, .chaseWand, .fetch: "!"
      case .eatTreat, .pettingResponse: "♡"
      default: ""
      }
    guard !symbol.isEmpty else {
      return
    }

    let attributes: [NSAttributedString.Key: Any] = [
      .font: NSFont.systemFont(ofSize: max(11, bounds.height * 0.14), weight: .bold),
      .foregroundColor: NSColor.white.withAlphaComponent(0.9),
    ]
    let size = symbol.size(withAttributes: attributes)
    symbol.draw(
      at: NSPoint(
        x: bounds.maxX - size.width - 5,
        y: bounds.maxY - size.height - 3
      ),
      withAttributes: attributes
    )
  }

  private static let palettes: [(body: NSColor, head: NSColor, highlight: NSColor)] = [
    (.systemOrange, .systemOrange, .systemYellow),
    (.systemGray, .lightGray, .white),
    (.systemBrown, .systemBrown, .systemOrange),
    (.systemIndigo, .systemPurple, .systemPink),
    (.systemTeal, .systemTeal, .systemMint),
    (.systemPink, .systemPink, .systemRed),
    (.darkGray, .gray, .lightGray),
    (.systemBlue, .systemBlue, .systemTeal),
    (.systemGreen, .systemGreen, .systemYellow),
  ]
}
