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
  override var canBecomeKey: Bool { false }
  override var canBecomeMain: Bool { false }
}

@MainActor
final class PetStageView: NSView {
  weak var interactionDelegate: PetInteractionDelegate?
  private var petViews: [String: PlaceholderPetView] = [:]
  private var propView: PropMarkerView?

  override var isFlipped: Bool { false }

  init(interactionDelegate: PetInteractionDelegate) {
    self.interactionDelegate = interactionDelegate
    super.init(frame: .zero)
    wantsLayer = true
    layer?.backgroundColor = NSColor.clear.cgColor
  }

  @available(*, unavailable)
  required init?(coder: NSCoder) {
    fatalError("init(coder:) is not supported")
  }

  func render(_ pets: [SimulatedPet], prop: WorldProp?) {
    let incomingIDs = Set(pets.map(\.id))
    let removedIDs = petViews.keys.filter { !incomingIDs.contains($0) }
    for id in removedIDs {
      petViews.removeValue(forKey: id)?.removeFromSuperview()
    }

    for (index, pet) in pets.enumerated() {
      let view: PlaceholderPetView
      if let existing = petViews[pet.id] {
        view = existing
      } else {
        view = PlaceholderPetView(
          petID: pet.id,
          species: pet.manifest.species,
          paletteIndex: index,
          interactionDelegate: interactionDelegate
        )
        petViews[pet.id] = view
        addSubview(view)
      }

      view.frame = NSRect(
        x: pet.position.x - pet.size.width / 2,
        y: pet.position.y - pet.size.height / 2,
        width: pet.size.width,
        height: pet.size.height
      )
      view.update(
        species: pet.manifest.species,
        action: pet.action,
        presentation: pet.presentation
      )
    }

    if let prop {
      let view: PropMarkerView
      if let existing = propView {
        view = existing
      } else {
        view = PropMarkerView()
        propView = view
        addSubview(view, positioned: .below, relativeTo: petViews.values.first)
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

  func visiblePet(at point: NSPoint) -> String? {
    for view in subviews.reversed().compactMap({ $0 as? PlaceholderPetView }) {
      let localPoint = convert(point, to: view)
      if view.containsVisiblePixel(localPoint) {
        return view.petID
      }
    }
    return nil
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
final class PlaceholderPetView: NSView {
  let petID: String
  private weak var interactionDelegate: PetInteractionDelegate?
  private var species: PetSpecies
  private var action: BehaviorAction = .idle
  private var presentation: PetPresentation = .active
  private let paletteIndex: Int
  private var centerOffsetInScreen: NSPoint = .zero
  private var mouseDownLocation: NSPoint = .zero
  private var draggedDistance: CGFloat = 0
  private var pettingFlashUntil: TimeInterval = 0

  override var isFlipped: Bool { false }

  init(
    petID: String,
    species: PetSpecies,
    paletteIndex: Int,
    interactionDelegate: PetInteractionDelegate?
  ) {
    self.petID = petID
    self.species = species
    self.paletteIndex = paletteIndex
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
    guard bounds.contains(point) else {
      return false
    }
    return bodyPath().contains(point)
      || headPath().contains(point)
      || leftEarPath().contains(point)
      || rightEarPath().contains(point)
  }

  func update(
    species: PetSpecies,
    action: BehaviorAction,
    presentation: PetPresentation
  ) {
    self.species = species
    self.action = action
    self.presentation = presentation
    needsDisplay = true
  }

  override func mouseDown(with event: NSEvent) {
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
    mouseDownLocation = mouseInScreen
    draggedDistance = 0
    interactionDelegate?.didBeginDragging(petID: petID)
  }

  override func mouseDragged(with event: NSEvent) {
    guard let window else {
      return
    }
    let mouse = window.convertPoint(toScreen: event.locationInWindow)
    draggedDistance = max(
      draggedDistance,
      hypot(
        mouse.x - mouseDownLocation.x,
        mouse.y - mouseDownLocation.y
      )
    )
    interactionDelegate?.didDrag(
      petID: petID,
      centerInScreen: NSPoint(
        x: mouse.x - centerOffsetInScreen.x,
        y: mouse.y - centerOffsetInScreen.y
      )
    )
  }

  override func mouseUp(with event: NSEvent) {
    guard let window else {
      return
    }
    let mouse = window.convertPoint(toScreen: event.locationInWindow)
    let center = NSPoint(
      x: mouse.x - centerOffsetInScreen.x,
      y: mouse.y - centerOffsetInScreen.y
    )
    interactionDelegate?.didFinishDragging(
      petID: petID,
      centerInScreen: center
    )

    if draggedDistance < 4 {
      pettingFlashUntil = ProcessInfo.processInfo.systemUptime + 0.45
      interactionDelegate?.didPet(petID: petID)
      needsDisplay = true
    }
  }

  override func draw(_ dirtyRect: NSRect) {
    super.draw(dirtyRect)
    NSGraphicsContext.current?.imageInterpolation = .none

    let palette = Self.palettes[paletteIndex % Self.palettes.count]
    let isPetting = ProcessInfo.processInfo.systemUptime < pettingFlashUntil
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
      case .eatTreat: "♡"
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
