import AppKit
import PetsDeskCore

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
  private var statusItem: NSStatusItem?
  private var runtime: DesktopPetRuntime?
  private var inactivityItems: [NSMenuItem] = []
  private var modeStatusItem: NSMenuItem?

  func applicationDidFinishLaunching(_ notification: Notification) {
    NSApp.setActivationPolicy(.accessory)
    let runtime = DesktopPetRuntime()
    runtime.start()
    self.runtime = runtime
    installStatusItem()
  }

  func applicationWillTerminate(_ notification: Notification) {
    runtime?.stop()
  }

  private func installStatusItem() {
    let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    item.button?.title = "🐾"

    let menu = NSMenu()
    menu.delegate = self
    let modeStatus = NSMenuItem(
      title: "自由模式",
      action: nil,
      keyEquivalent: ""
    )
    modeStatus.isEnabled = false
    menu.addItem(modeStatus)
    menu.addItem(.separator())
    modeStatusItem = modeStatus
    menu.addItem(
      withTitle: "全部放出",
      action: #selector(showAllPets),
      keyEquivalent: ""
    )
    menu.addItem(
      withTitle: "隐藏全部",
      action: #selector(hideAllPets),
      keyEquivalent: ""
    )
    menu.addItem(.separator())

    let inactivityItem = NSMenuItem(
      title: "闲置后放风",
      action: nil,
      keyEquivalent: ""
    )
    let inactivityMenu = NSMenu()
    for minutes in [1, 5, 10, 15] {
      let option = NSMenuItem(
        title: "\(minutes) 分钟",
        action: #selector(changeInactivityDelay(_:)),
        keyEquivalent: ""
      )
      option.representedObject = Double(minutes * 60)
      option.target = self
      inactivityItems.append(option)
      inactivityMenu.addItem(option)
    }
    inactivityItem.submenu = inactivityMenu
    menu.addItem(inactivityItem)
    menu.addItem(.separator())

    let propsItem = NSMenuItem(
      title: "道具",
      action: nil,
      keyEquivalent: ""
    )
    let propsMenu = NSMenu()
    for (title, kind) in [
      ("激光笔（跟随鼠标）", PropKind.laser),
      ("逗猫棒（跟随鼠标）", PropKind.catWand),
      ("飞盘（点桌面放置）", PropKind.frisbee),
      ("零食（点桌面放置）", PropKind.treat),
    ] {
      let option = NSMenuItem(
        title: title,
        action: #selector(activateProp(_:)),
        keyEquivalent: ""
      )
      option.target = self
      option.representedObject = kind.rawValue
      propsMenu.addItem(option)
    }
    propsMenu.addItem(.separator())
    let clearProps = NSMenuItem(
      title: "收起道具",
      action: #selector(clearProp),
      keyEquivalent: ""
    )
    clearProps.target = self
    propsMenu.addItem(clearProps)
    propsItem.submenu = propsMenu
    menu.addItem(propsItem)
    menu.addItem(.separator())

    menu.addItem(
      withTitle: "退出 petsdesk",
      action: #selector(quit),
      keyEquivalent: "q"
    )

    item.menu = menu
    statusItem = item
  }

  func menuNeedsUpdate(_ menu: NSMenu) {
    modeStatusItem?.title = runtime?.modeStatusText ?? "自由模式"
    let selected = runtime?.inactivityDelaySeconds ?? 300
    for item in inactivityItems {
      let seconds = item.representedObject as? Double
      item.state = seconds == selected ? .on : .off
    }
  }

  @objc
  private func showAllPets() {
    runtime?.showAll()
  }

  @objc
  private func hideAllPets() {
    runtime?.hideAll()
  }

  @objc
  private func changeInactivityDelay(_ sender: NSMenuItem) {
    guard let seconds = sender.representedObject as? Double else {
      return
    }
    runtime?.setInactivityDelay(seconds: seconds)
  }

  @objc
  private func activateProp(_ sender: NSMenuItem) {
    guard let rawValue = sender.representedObject as? String,
      let kind = PropKind(rawValue: rawValue)
    else {
      return
    }
    runtime?.activateProp(kind)
  }

  @objc
  private func clearProp() {
    runtime?.activateProp(nil)
  }

  @objc
  private func quit() {
    NSApp.terminate(nil)
  }
}

@main
enum PetsDeskApplication {
  @MainActor
  static func main() {
    let application = NSApplication.shared
    let delegate = AppDelegate()
    application.delegate = delegate
    application.run()
  }
}
