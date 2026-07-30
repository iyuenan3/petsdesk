import AppKit
import ImageIO
import PetsDeskCore
import QuartzCore

@MainActor
final class PetRenderAssets {
  let manifest: PetManifest
  let previewSequence: AnimationPreviewSequence?
  private let framesDirectoryURL: URL
  private var frameCache: [String: PetRenderFrame] = [:]

  init(pet: LoadedPet) {
    manifest = pet.manifest
    previewSequence = AnimationPreviewSequence(
      environment: ProcessInfo.processInfo.environment,
      availableAnimations: Set(pet.manifest.animations.keys)
    )
    framesDirectoryURL = pet.directoryURL.appendingPathComponent(
      "frames",
      isDirectory: true
    )
  }

  func animationName(
    for action: BehaviorAction,
    presentation: PetPresentation
  ) -> String {
    switch presentation {
    case .dragging:
      return preferredAnimation(["held", "idle"])
    case .hidden:
      return preferredAnimation(["edge-peek", "idle"])
    case .active:
      break
    }

    if manifest.animations[action.rawValue] != nil {
      return action.rawValue
    }
    if action == .socialRest, manifest.animations["sleep"] != nil {
      return "sleep"
    }
    if let capability = action.requiredCapability,
      manifest.animations[capability.rawValue] != nil
    {
      return capability.rawValue
    }
    if action == .run || action == .flee,
      manifest.animations["walk"] != nil
    {
      return "walk"
    }
    return preferredAnimation(["idle"])
  }

  func animation(named name: String) -> AnimationDefinition? {
    manifest.animations[name]
  }

  func frame(named name: String) -> PetRenderFrame? {
    let normalizedName =
      name.hasSuffix(".png")
      ? String(name.dropLast(4))
      : name
    if let cached = frameCache[normalizedName] {
      return cached
    }

    let url =
      framesDirectoryURL
      .appendingPathComponent(normalizedName)
      .appendingPathExtension("png")
    guard
      let source = CGImageSourceCreateWithURL(url as CFURL, nil),
      let image = CGImageSourceCreateImageAtIndex(source, 0, nil),
      let alphaMask = PetFrameAlphaMask(image: image)
    else {
      return nil
    }

    let frame = PetRenderFrame(image: image, alphaMask: alphaMask)
    frameCache[normalizedName] = frame
    return frame
  }

  private func preferredAnimation(_ names: [String]) -> String {
    names.first { manifest.animations[$0] != nil } ?? "idle"
  }
}

struct AnimationPreviewSequence {
  let animationNames: [String]
  let secondsPerAnimation: TimeInterval

  init?(
    environment: [String: String],
    availableAnimations: Set<String>
  ) {
    let names =
      environment["PETSDESK_PREVIEW_ACTIONS"]?
      .split(separator: ",")
      .map {
        $0.trimmingCharacters(in: .whitespacesAndNewlines)
      }
      .filter {
        !$0.isEmpty && availableAnimations.contains($0)
      }
      ?? []
    guard !names.isEmpty else {
      return nil
    }
    animationNames = names
    let configuredSeconds = Double(
      environment["PETSDESK_PREVIEW_ACTION_SECONDS"] ?? ""
    )
    secondsPerAnimation = min(
      30,
      max(0.5, configuredSeconds ?? 2.5)
    )
  }

  func animationName(at elapsed: TimeInterval) -> String {
    let index =
      Int(max(0, elapsed) / secondsPerAnimation)
      % animationNames.count
    return animationNames[index]
  }
}

struct PetRenderFrame {
  var image: CGImage
  var alphaMask: PetFrameAlphaMask
}

struct PetFrameAlphaMask {
  let width: Int
  let height: Int
  private let values: [UInt8]

  init?(image: CGImage) {
    let imageWidth = image.width
    let imageHeight = image.height
    guard imageWidth > 0, imageHeight > 0 else {
      return nil
    }

    var rgba = [UInt8](
      repeating: 0,
      count: imageWidth * imageHeight * 4
    )
    let didDraw = rgba.withUnsafeMutableBytes { bytes in
      guard
        let context = CGContext(
          data: bytes.baseAddress,
          width: imageWidth,
          height: imageHeight,
          bitsPerComponent: 8,
          bytesPerRow: imageWidth * 4,
          space: CGColorSpaceCreateDeviceRGB(),
          bitmapInfo:
            CGBitmapInfo.byteOrder32Big.rawValue
            | CGImageAlphaInfo.premultipliedLast.rawValue
        )
      else {
        return false
      }
      context.translateBy(x: 0, y: CGFloat(imageHeight))
      context.scaleBy(x: 1, y: -1)
      context.draw(
        image,
        in: CGRect(
          x: 0,
          y: 0,
          width: imageWidth,
          height: imageHeight
        )
      )
      return true
    }
    guard didDraw else {
      return nil
    }
    width = imageWidth
    height = imageHeight
    values = stride(from: 3, to: rgba.count, by: 4).map {
      rgba[$0]
    }
  }

  func contains(
    normalizedX: Double,
    normalizedYFromTop: Double,
    threshold: UInt8 = 8
  ) -> Bool {
    let x = min(
      width - 1,
      max(0, Int(normalizedX * Double(width)))
    )
    let y = min(
      height - 1,
      max(0, Int(normalizedYFromTop * Double(height)))
    )
    return values[y * width + x] >= threshold
  }
}

@MainActor
final class ImagePetView: InteractivePetView {
  private let assets: PetRenderAssets
  private let contentLayer = CALayer()
  private let imageLayer = CALayer()
  private let badgeLayer = CATextLayer()
  private var currentAnimationName = ""
  private var currentFrameName = ""
  private var animationFrameCursor = 0.0
  private var lastAnimationAdvanceAt =
    ProcessInfo.processInfo.systemUptime
  private var currentFrame: PetRenderFrame?
  private var facing: DefaultFacing
  private let previewStartedAt =
    ProcessInfo.processInfo.systemUptime

  init?(
    petID: String,
    species: PetSpecies,
    assets: PetRenderAssets,
    interactionDelegate: PetInteractionDelegate?
  ) {
    self.assets = assets
    facing = assets.manifest.art.defaultFacing
    super.init(
      petID: petID,
      species: species,
      interactionDelegate: interactionDelegate
    )

    guard let rootLayer = layer else {
      return nil
    }
    rootLayer.addSublayer(contentLayer)
    contentLayer.addSublayer(imageLayer)
    rootLayer.addSublayer(badgeLayer)

    imageLayer.contentsGravity = .resize
    imageLayer.magnificationFilter = .linear
    imageLayer.minificationFilter = .trilinear
    imageLayer.allowsEdgeAntialiasing = true

    badgeLayer.alignmentMode = .center
    badgeLayer.foregroundColor = NSColor.white.withAlphaComponent(0.94).cgColor
    badgeLayer.font = NSFont.systemFont(ofSize: 14, weight: .bold)
    badgeLayer.fontSize = 14
    badgeLayer.shadowColor = NSColor.black.cgColor
    badgeLayer.shadowOpacity = 0.45
    badgeLayer.shadowRadius = 2
    badgeLayer.shadowOffset = CGSize(width: 0, height: -1)

    refreshAppearance(resetAnimation: true)
    guard currentFrame != nil else {
      return nil
    }
  }

  @available(*, unavailable)
  required init?(coder: NSCoder) {
    fatalError("init(coder:) is not supported")
  }

  override func layout() {
    super.layout()
    let canvasHeight = max(1, assets.manifest.art.canvas[safe: 1] ?? 1)
    let anchorYFromBottom =
      1
      - (assets.manifest.art.feetAnchor[safe: 1] ?? canvasHeight)
      / canvasHeight

    contentLayer.bounds = bounds
    contentLayer.anchorPoint = CGPoint(
      x: 0.5,
      y: min(1, max(0, anchorYFromBottom))
    )
    contentLayer.position = CGPoint(
      x: bounds.midX,
      y: bounds.height * contentLayer.anchorPoint.y
    )
    imageLayer.frame = contentLayer.bounds

    let badgeSize = max(18, bounds.height * 0.2)
    badgeLayer.frame = CGRect(
      x: bounds.maxX - badgeSize - 4,
      y: bounds.maxY - badgeSize - 2,
      width: badgeSize,
      height: badgeSize
    )
    badgeLayer.fontSize = max(11, bounds.height * 0.14)
    badgeLayer.contentsScale = window?.backingScaleFactor ?? 2
  }

  override func containsVisiblePixel(_ point: NSPoint) -> Bool {
    guard bounds.contains(point), let currentFrame else {
      return false
    }
    var normalizedX = Double(point.x / max(1, bounds.width))
    if isHorizontallyMirrored {
      normalizedX = 1 - normalizedX
    }
    let normalizedYFromTop =
      1 - Double(point.y / max(1, bounds.height))
    return currentFrame.alphaMask.contains(
      normalizedX: normalizedX,
      normalizedYFromTop: normalizedYFromTop
    )
  }

  override func appearanceDidChange() {
    refreshAppearance(resetAnimation: true)
  }

  override func velocityDidChange() {
    guard abs(velocityX) >= 2 else {
      return
    }
    facing = velocityX > 0 ? .right : .left
    updateMirroring()
  }

  override func advanceAnimation(at time: TimeInterval) {
    updatePreviewAnimation(at: time)
    guard
      let animation = assets.animation(named: currentAnimationName),
      !animation.frames.isEmpty
    else {
      return
    }

    if currentAnimationName == "look-at",
      animation.frames.count == 16
    {
      displayLookAtFrame(from: animation)
      return
    }

    let frameIndex: Int
    if animation.frames.count == 1 {
      frameIndex = 0
    } else {
      let elapsed = max(
        0,
        min(0.25, time - lastAnimationAdvanceAt)
      )
      lastAnimationAdvanceAt = time
      animationFrameCursor +=
        elapsed * effectiveFramesPerSecond(for: animation)
      let elapsedFrames = max(0, Int(animationFrameCursor))
      frameIndex =
        animation.loop
        ? elapsedFrames % animation.frames.count
        : min(animation.frames.count - 1, elapsedFrames)
    }
    displayFrame(named: animation.frames[frameIndex])
  }

  private var isHorizontallyMirrored: Bool {
    if currentAnimationName == "look-at" {
      return false
    }
    return effectiveFacing != assets.manifest.art.defaultFacing
  }

  private var effectiveFacing: DefaultFacing {
    switch presentation {
    case .hidden(.left):
      return .right
    case .hidden(.right), .hidden(.bottom):
      return .left
    case .active, .dragging:
      return facing
    }
  }

  private func refreshAppearance(resetAnimation: Bool) {
    let now = ProcessInfo.processInfo.systemUptime
    let animationName = resolvedAnimationName(at: now)
    if resetAnimation || currentAnimationName != animationName {
      currentAnimationName = animationName
      animationFrameCursor = 0
      lastAnimationAdvanceAt = now
    }
    advanceAnimation(at: lastAnimationAdvanceAt)
    updateMirroring()
    updateBadge()
    updateBreathing()
  }

  private func resolvedAnimationName(at time: TimeInterval) -> String {
    if presentation == .active,
      let sequence = assets.previewSequence
    {
      return sequence.animationName(at: time - previewStartedAt)
    }
    return assets.animationName(
      for: action,
      presentation: presentation
    )
  }

  private func updatePreviewAnimation(at time: TimeInterval) {
    guard presentation == .active,
      assets.previewSequence != nil
    else {
      return
    }
    let animationName = resolvedAnimationName(at: time)
    guard animationName != currentAnimationName else {
      return
    }
    currentAnimationName = animationName
    animationFrameCursor = 0
    lastAnimationAdvanceAt = time
    updateMirroring()
    updateBadge()
    updateBreathing()
  }

  private func displayLookAtFrame(
    from animation: AnimationDefinition
  ) {
    guard let window else {
      displayFrame(named: animation.frames[0])
      return
    }
    let petCenter = CGPoint(
      x: window.frame.midX,
      y: window.frame.midY
    )
    let pointer = NSEvent.mouseLocation
    let deltaX = pointer.x - petCenter.x
    let deltaY = pointer.y - petCenter.y
    var degrees = atan2(deltaX, deltaY) * 180 / .pi
    if degrees < 0 {
      degrees += 360
    }
    let index =
      Int((degrees / 22.5).rounded())
      % animation.frames.count
    displayFrame(named: animation.frames[index])
  }

  private func displayFrame(named name: String) {
    guard name != currentFrameName || currentFrame == nil,
      let frame = assets.frame(named: name)
    else {
      return
    }
    currentFrameName = name
    currentFrame = frame
    imageLayer.contents = frame.image
    imageLayer.contentsScale = window?.backingScaleFactor ?? 2
  }

  private func updateMirroring() {
    imageLayer.setAffineTransform(
      CGAffineTransform(
        scaleX: isHorizontallyMirrored ? -1 : 1,
        y: 1
      )
    )
  }

  private func updateBadge() {
    let symbol: String
    if isPettingFeedbackActive {
      symbol = "♡"
    } else if assets.previewSequence != nil,
      presentation == .active
    {
      symbol = ""
    } else {
      symbol =
        switch action {
        case .sleep, .socialRest: "z"
        case .run, .flee: "»"
        case .groom: "·"
        case .playBow, .pounce, .chaseLight, .chaseWand, .fetch: "!"
        case .eatTreat, .pettingResponse: "♡"
        default: ""
        }
    }
    badgeLayer.string = symbol
    badgeLayer.isHidden = symbol.isEmpty
  }

  private func updateBreathing() {
    let frameCount =
      assets.animation(named: currentAnimationName)?.frames.count
      ?? 0
    let shouldBreathe =
      presentation == .active
      && frameCount == 1
      && ["idle", "sleep", "petting-response"].contains(
        currentAnimationName
      )
    let animationKey = "petsdesk.breathing"
    if shouldBreathe {
      guard contentLayer.animation(forKey: animationKey) == nil else {
        return
      }
      let breathing = CABasicAnimation(keyPath: "transform.scale.y")
      breathing.fromValue = 1
      breathing.toValue = 1.012
      breathing.duration = action == .sleep ? 3.2 : 2.7
      breathing.autoreverses = true
      breathing.repeatCount = .infinity
      breathing.timingFunction = CAMediaTimingFunction(
        name: .easeInEaseOut
      )
      contentLayer.add(breathing, forKey: animationKey)
    } else {
      contentLayer.removeAnimation(forKey: animationKey)
    }
  }

  private func effectiveFramesPerSecond(
    for animation: AnimationDefinition
  ) -> Double {
    let authoredFPS = max(0.1, animation.fps ?? 1)
    guard
      let authoredSpeed = animation.speed,
      authoredSpeed > 0,
      movementSpeed >= 2
    else {
      return authoredFPS
    }
    let speedRatio = movementSpeed / authoredSpeed
    return authoredFPS * min(3, max(0.35, speedRatio))
  }
}

extension Array {
  fileprivate subscript(safe index: Int) -> Element? {
    indices.contains(index) ? self[index] : nil
  }
}
