// FindMyWindow — Command-Tab for every window on macOS, including minimized ones, with live previews.
// Single-file menu bar app. Build with scripts/build.sh (no Xcode project).

import AppKit
import ServiceManagement

// MARK: - Configuration

enum Config {
    static let takeoverEnabledKey = "commandTabTakeoverEnabled"

    static func isTakeoverEnabled(defaults: UserDefaults = .standard) -> Bool {
        if defaults.object(forKey: takeoverEnabledKey) == nil {
            return true
        }
        return defaults.bool(forKey: takeoverEnabledKey)
    }

    static func setTakeoverEnabled(_ enabled: Bool, defaults: UserDefaults = .standard) {
        defaults.set(enabled, forKey: takeoverEnabledKey)
    }
}

// MARK: - macOS runtime

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private var statusItem: NSStatusItem!
    private var takeoverItem: NSMenuItem!
    private var loginItem: NSMenuItem!

    func applicationDidFinishLaunching(_ notification: Notification) {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        if let button = statusItem.button {
            let image = NSImage(systemSymbolName: "macwindow.on.rectangle", accessibilityDescription: "FindMyWindow")
            image?.isTemplate = true
            button.image = image
        }

        let menu = NSMenu()
        menu.delegate = self

        takeoverItem = menu.addItem(withTitle: "Take Over Command-Tab", action: #selector(toggleTakeover), keyEquivalent: "")
        takeoverItem.target = self
        menu.addItem(.separator())

        loginItem = menu.addItem(withTitle: "Launch at Login", action: #selector(toggleLaunchAtLogin), keyEquivalent: "")
        loginItem.target = self
        menu.addItem(.separator())

        menu.addItem(withTitle: "Quit FindMyWindow", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        statusItem.menu = menu
        refreshMenu()
    }

    private func refreshMenu() {
        takeoverItem.state = Config.isTakeoverEnabled() ? .on : .off
        loginItem.state = SMAppService.mainApp.status == .enabled ? .on : .off
    }

    func menuWillOpen(_ menu: NSMenu) { refreshMenu() }

    @objc private func toggleTakeover() {
        Config.setTakeoverEnabled(!Config.isTakeoverEnabled())
        refreshMenu()
    }

    @objc private func toggleLaunchAtLogin() {
        do {
            if SMAppService.mainApp.status == .enabled {
                try SMAppService.mainApp.unregister()
            } else {
                try SMAppService.mainApp.register()
            }
        } catch {
            let alert = NSAlert(error: error)
            alert.informativeText = "Move FindMyWindow to your Applications folder and try again.\n\n\(error.localizedDescription)"
            alert.runModal()
        }
        refreshMenu()
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
