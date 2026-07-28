import AppKit
import Foundation

@MainActor
final class ScrollProbeView: NSView {
  var statusText = "在这里滚动，事件计数应增加" {
    didSet {
      needsDisplay = true
      setAccessibilityValue(statusText)
    }
  }

  private let onScroll: (CGFloat, CGFloat) -> Void

  init(onScroll: @escaping (CGFloat, CGFloat) -> Void) {
    self.onScroll = onScroll
    super.init(frame: .zero)
    wantsLayer = true
    layer?.backgroundColor = NSColor.controlBackgroundColor.cgColor
    layer?.cornerRadius = 8
    setAccessibilityElement(true)
    setAccessibilityRole(.scrollArea)
    setAccessibilityLabel("底层滚轮验收区域")
    setAccessibilityIdentifier("underlying-scroll-target")
    setAccessibilityValue(statusText)
  }

  @available(*, unavailable)
  required init?(coder: NSCoder) {
    fatalError("init(coder:) is not supported")
  }

  override func scrollWheel(with event: NSEvent) {
    onScroll(event.scrollingDeltaX, event.scrollingDeltaY)
  }

  override func draw(_ dirtyRect: NSRect) {
    super.draw(dirtyRect)
    let attributes: [NSAttributedString.Key: Any] = [
      .font: NSFont.monospacedSystemFont(
        ofSize: 14,
        weight: .regular
      ),
      .foregroundColor: NSColor.labelColor,
    ]
    let size = statusText.size(withAttributes: attributes)
    statusText.draw(
      at: NSPoint(
        x: bounds.midX - size.width / 2,
        y: bounds.midY - size.height / 2
      ),
      withAttributes: attributes
    )
  }
}

@MainActor
final class InteractionProbeDelegate: NSObject, NSApplicationDelegate {
  private var window: NSWindow?
  private let clickButton = NSButton(
    title: "底层按钮：点击计数 0",
    target: nil,
    action: nil
  )
  private let focusField = NSTextField(
    string: "FOCUS-SENTINEL"
  )
  private let stateLabel = NSTextField(
    labelWithString: "等待应用启动"
  )
  private var clickCount = 0
  private var scrollCount = 0
  private var accumulatedScroll = CGPoint.zero
  private lazy var scrollTarget = ScrollProbeView {
    [weak self] deltaX, deltaY in
    self?.scrollReceived(deltaX: deltaX, deltaY: deltaY)
  }

  func applicationDidFinishLaunching(_ notification: Notification) {
    let contentRect = NSRect(
      x: 0,
      y: 0,
      width: 720,
      height: 520
    )
    let window = NSWindow(
      contentRect: contentRect,
      styleMask: [.titled, .closable, .miniaturizable, .resizable],
      backing: .buffered,
      defer: false
    )
    window.title = "PetsDesk Interaction Probe"
    window.isReleasedWhenClosed = false
    window.center()

    let contentView = NSView(frame: contentRect)
    contentView.wantsLayer = true
    contentView.layer?.backgroundColor =
      NSColor.windowBackgroundColor.cgColor

    let heading = NSTextField(
      labelWithString: "桌面宠物真实交互验收"
    )
    heading.font = .systemFont(ofSize: 24, weight: .semibold)
    heading.alignment = .center

    let instructions = NSTextField(
      wrappingLabelWithString:
        """
        1. 先点击下方按钮，确认底层窗口可以收到事件。
        2. 把一只宠物拖到按钮上，再点击同一点，计数不应增加。
        3. 把宠物拖走，再点击按钮，计数应继续增加。
        4. 保持文本框焦点，点击或拖动宠物后继续输入，文本应仍进入这里。
        5. 在滚轮区域滚动，确认宠物窗口之外的滚轮可以到达底层窗口。
        """
    )
    instructions.font = .systemFont(ofSize: 15)
    instructions.alignment = .left

    clickButton.bezelStyle = .rounded
    clickButton.font = .systemFont(ofSize: 20, weight: .medium)
    clickButton.target = self
    clickButton.action = #selector(buttonClicked)
    clickButton.setAccessibilityIdentifier("underlying-click-target")

    focusField.font = .monospacedSystemFont(ofSize: 17, weight: .regular)
    focusField.placeholderString = "焦点哨兵"
    focusField.setAccessibilityIdentifier("focus-sentinel")

    stateLabel.font = .monospacedSystemFont(ofSize: 14, weight: .regular)
    stateLabel.alignment = .center
    stateLabel.setAccessibilityIdentifier("probe-state")

    let stack = NSStackView(
      views: [
        heading,
        instructions,
        clickButton,
        scrollTarget,
        focusField,
        stateLabel,
      ]
    )
    stack.orientation = .vertical
    stack.alignment = .centerX
    stack.spacing = 22
    stack.edgeInsets = NSEdgeInsets(
      top: 30,
      left: 40,
      bottom: 30,
      right: 40
    )
    stack.translatesAutoresizingMaskIntoConstraints = false
    contentView.addSubview(stack)

    heading.widthAnchor.constraint(equalToConstant: 620).isActive = true
    instructions.widthAnchor.constraint(equalToConstant: 620).isActive = true
    clickButton.widthAnchor.constraint(equalToConstant: 360).isActive = true
    clickButton.heightAnchor.constraint(equalToConstant: 58).isActive = true
    scrollTarget.widthAnchor.constraint(equalToConstant: 440).isActive = true
    scrollTarget.heightAnchor.constraint(equalToConstant: 54).isActive = true
    focusField.widthAnchor.constraint(equalToConstant: 440).isActive = true
    stateLabel.widthAnchor.constraint(equalToConstant: 620).isActive = true
    NSLayoutConstraint.activate([
      stack.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
      stack.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
      stack.topAnchor.constraint(equalTo: contentView.topAnchor),
      stack.bottomAnchor.constraint(equalTo: contentView.bottomAnchor),
    ])

    window.contentView = contentView
    window.makeKeyAndOrderFront(nil)
    self.window = window

    NSApp.setActivationPolicy(.regular)
    NSApp.activate(ignoringOtherApps: true)
    window.makeFirstResponder(focusField)
    updateState(event: "started")
  }

  func applicationDidBecomeActive(_ notification: Notification) {
    updateState(event: "became-active")
  }

  func applicationDidResignActive(_ notification: Notification) {
    updateState(event: "resigned-active")
  }

  func applicationShouldTerminateAfterLastWindowClosed(
    _ sender: NSApplication
  ) -> Bool {
    true
  }

  @objc
  private func buttonClicked() {
    clickCount += 1
    clickButton.title = "底层按钮：点击计数 \(clickCount)"
    updateState(event: "button-\(clickCount)")
  }

  private func scrollReceived(deltaX: CGFloat, deltaY: CGFloat) {
    scrollCount += 1
    accumulatedScroll.x += deltaX
    accumulatedScroll.y += deltaY
    scrollTarget.statusText =
      "滚轮事件 \(scrollCount) · Δx "
      + "\(Int(accumulatedScroll.x)) · Δy "
      + "\(Int(accumulatedScroll.y))"
    updateState(event: "scroll-\(scrollCount)")
  }

  private func updateState(event: String) {
    guard let window else {
      return
    }
    let firstResponder: String =
      window.firstResponder === focusField.currentEditor()
      ? "focus-field"
      : String(describing: type(of: window.firstResponder))
    let state =
      "event=\(event) active=\(NSApp.isActive) key=\(window.isKeyWindow) "
      + "first-responder=\(firstResponder) clicks=\(clickCount) "
      + "scrolls=\(scrollCount)"
    stateLabel.stringValue = state
    print("PROBE \(state)")
    fflush(stdout)
  }
}

@main
@MainActor
struct PetsDeskInteractionProbe {
  static func main() {
    let application = NSApplication.shared
    let delegate = InteractionProbeDelegate()
    application.delegate = delegate
    application.run()
    _ = delegate
  }
}
