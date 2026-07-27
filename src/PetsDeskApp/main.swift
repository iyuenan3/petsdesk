import AppKit
import PetsDeskCore

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        installStatusItem()
    }

    private func installStatusItem() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        item.button?.title = "🐾"

        let menu = NSMenu()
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
        menu.addItem(
            withTitle: "退出 petsdesk",
            action: #selector(quit),
            keyEquivalent: "q"
        )

        item.menu = menu
        statusItem = item
    }

    @objc
    private func showAllPets() {}

    @objc
    private func hideAllPets() {}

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
