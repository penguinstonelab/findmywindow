// FindMyWindow — Command-Tab for every window on macOS, including minimized ones, with live previews.
// Single-file menu bar app. Build with scripts/build.sh (no Xcode project).

import AppKit
import ApplicationServices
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

// MARK: - Command-Tab state machine

enum KeyCode {
    static let tab: Int64 = 48
    static let escape: Int64 = 53
    static let returnKey: Int64 = 36
    static let leftArrow: Int64 = 123
    static let rightArrow: Int64 = 124
    static let downArrow: Int64 = 125
    static let upArrow: Int64 = 126
}

struct KeyModifiers: Equatable {
    var command: Bool = false
    var shift: Bool = false
    var option: Bool = false
    var control: Bool = false

    init(command: Bool = false, shift: Bool = false, option: Bool = false, control: Bool = false) {
        self.command = command
        self.shift = shift
        self.option = option
        self.control = control
    }

    init(cgFlags: CGEventFlags) {
        self.command = cgFlags.contains(.maskCommand)
        self.shift = cgFlags.contains(.maskShift)
        self.option = cgFlags.contains(.maskAlternate)
        self.control = cgFlags.contains(.maskControl)
    }
}

enum SwitcherCommand: Equatable {
    case none
    case open(selectedIndex: Int)
    case move(selectedIndex: Int)
    case commit(selectedIndex: Int)
    case cancel
}

enum KeyDecision: Equatable {
    case passThrough
    case consume(SwitcherCommand)
}

/// Pure state machine for Command-Tab / Command-Shift-Tab stepping, arrow navigation, Escape cancel,
/// and Command-release commit. Never swallows events when disabled or unrelated.
final class SwitcherStateMachine {
    private(set) var isEnabled: Bool
    private(set) var isActive: Bool = false
    private(set) var itemCount: Int = 0
    private(set) var selectedIndex: Int = 0

    init(enabled: Bool = true) {
        self.isEnabled = enabled
    }

    func setEnabled(_ enabled: Bool) -> SwitcherCommand {
        isEnabled = enabled
        if !enabled && isActive {
            return reset()
        }
        return .none
    }

    func cancel() -> SwitcherCommand {
        guard isActive else { return .none }
        return reset()
    }

    func commitIndex(_ index: Int) -> SwitcherCommand {
        guard isActive, index >= 0, index < itemCount else { return .none }
        isActive = false
        itemCount = 0
        selectedIndex = 0
        return .commit(selectedIndex: index)
    }

    func handleKeyDown(keyCode: Int64, modifiers: KeyModifiers, itemCountProvider: () -> Int) -> KeyDecision {
        guard isEnabled else { return .passThrough }

        if !isActive {
            guard keyCode == KeyCode.tab,
                  modifiers.command,
                  !modifiers.option,
                  !modifiers.control else {
                return .passThrough
            }
            let count = itemCountProvider()
            guard count > 0 else {
                return .passThrough
            }
            isActive = true
            itemCount = count
            if count == 1 {
                selectedIndex = 0
            } else {
                selectedIndex = modifiers.shift ? (count - 1) : 1
            }
            return .consume(.open(selectedIndex: selectedIndex))
        }

        if keyCode == KeyCode.escape {
            return .consume(reset())
        }

        if keyCode == KeyCode.returnKey {
            let chosen = selectedIndex
            isActive = false
            itemCount = 0
            selectedIndex = 0
            return .consume(.commit(selectedIndex: chosen))
        }

        if keyCode == KeyCode.tab && modifiers.command {
            let delta = modifiers.shift ? -1 : 1
            return .consume(step(by: delta))
        }

        if keyCode == KeyCode.rightArrow || keyCode == KeyCode.downArrow {
            return .consume(step(by: 1))
        }

        if keyCode == KeyCode.leftArrow || keyCode == KeyCode.upArrow {
            return .consume(step(by: -1))
        }

        return .passThrough
    }

    func handleKeyUp(keyCode: Int64) -> KeyDecision {
        guard isEnabled, isActive else { return .passThrough }
        switch keyCode {
        case KeyCode.tab, KeyCode.leftArrow, KeyCode.rightArrow, KeyCode.upArrow, KeyCode.downArrow:
            return .consume(.none)
        default:
            return .passThrough
        }
    }

    func handleFlagsChanged(modifiers: KeyModifiers) -> SwitcherCommand {
        guard isActive else { return .none }
        if !modifiers.command {
            let chosen = selectedIndex
            isActive = false
            itemCount = 0
            selectedIndex = 0
            return .commit(selectedIndex: chosen)
        }
        return .none
    }

    private func step(by delta: Int) -> SwitcherCommand {
        guard itemCount > 0 else { return reset() }
        selectedIndex = (selectedIndex + delta % itemCount + itemCount) % itemCount
        return .move(selectedIndex: selectedIndex)
    }

    private func reset() -> SwitcherCommand {
        isActive = false
        itemCount = 0
        selectedIndex = 0
        return .cancel
    }
}

// MARK: - macOS runtime

final class CommandTabTap {
    let stateMachine: SwitcherStateMachine
    var itemCountProvider: () -> Int = { 0 }
    var onCommand: (SwitcherCommand) -> Void = { _ in }

    private var tap: CFMachPort?
    private var runLoopSource: CFRunLoopSource?

    var isRunning: Bool { tap != nil }

    init(enabled: Bool) {
        self.stateMachine = SwitcherStateMachine(enabled: enabled)
    }

    @discardableResult
    func start() -> Bool {
        guard stateMachine.isEnabled else { return false }
        if tap != nil { return true }
        guard AXIsProcessTrusted() else { return false }

        let types: [CGEventType] = [.keyDown, .keyUp, .flagsChanged]
        let mask = types.reduce(CGEventMask(0)) { $0 | (CGEventMask(1) << $1.rawValue) }
        let userInfo = Unmanaged.passUnretained(self).toOpaque()

        guard let createdTap = CGEvent.tapCreate(
            tap: .cgSessionEventTap,
            place: .headInsertEventTap,
            options: .defaultTap,
            eventsOfInterest: mask,
            callback: { _, type, event, refcon in
                guard let refcon else { return Unmanaged.passUnretained(event) }
                let owner = Unmanaged<CommandTabTap>.fromOpaque(refcon).takeUnretainedValue()
                return owner.handleEvent(type: type, event: event)
            },
            userInfo: userInfo
        ) else {
            return false
        }

        let source = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, createdTap, 0)
        CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
        CGEvent.tapEnable(tap: createdTap, enable: true)
        tap = createdTap
        runLoopSource = source
        return true
    }

    /// Immediately hands Command-Tab back to macOS by disabling and invalidating the event tap.
    func stop() {
        let cancelCmd = stateMachine.cancel()
        if cancelCmd != .none {
            onCommand(cancelCmd)
        }
        if let existingTap = tap {
            CGEvent.tapEnable(tap: existingTap, enable: false)
            CFMachPortInvalidate(existingTap)
        }
        if let source = runLoopSource {
            CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .commonModes)
        }
        tap = nil
        runLoopSource = nil
    }

    func setEnabled(_ enabled: Bool) {
        let cmd = stateMachine.setEnabled(enabled)
        if cmd != .none {
            onCommand(cmd)
        }
        if enabled {
            _ = start()
        } else {
            stop()
        }
    }

    private func handleEvent(type: CGEventType, event: CGEvent) -> Unmanaged<CGEvent>? {
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            let cancelCmd = stateMachine.cancel()
            if cancelCmd != .none {
                DispatchQueue.main.async { [weak self] in self?.onCommand(cancelCmd) }
            }
            if stateMachine.isEnabled, let existingTap = tap {
                CGEvent.tapEnable(tap: existingTap, enable: true)
            }
            return Unmanaged.passUnretained(event)
        }

        let modifiers = KeyModifiers(cgFlags: event.flags)
        switch type {
        case .keyDown:
            let keyCode = event.getIntegerValueField(.keyboardEventKeycode)
            let decision = stateMachine.handleKeyDown(
                keyCode: keyCode,
                modifiers: modifiers,
                itemCountProvider: itemCountProvider
            )
            switch decision {
            case .passThrough:
                return Unmanaged.passUnretained(event)
            case .consume(let cmd):
                if cmd != .none {
                    DispatchQueue.main.async { [weak self] in self?.onCommand(cmd) }
                }
                return nil
            }

        case .keyUp:
            let keyCode = event.getIntegerValueField(.keyboardEventKeycode)
            switch stateMachine.handleKeyUp(keyCode: keyCode) {
            case .passThrough:
                return Unmanaged.passUnretained(event)
            case .consume:
                return nil
            }

        case .flagsChanged:
            let cmd = stateMachine.handleFlagsChanged(modifiers: modifiers)
            if cmd != .none {
                DispatchQueue.main.async { [weak self] in self?.onCommand(cmd) }
            }
            return Unmanaged.passUnretained(event)

        default:
            return Unmanaged.passUnretained(event)
        }
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private var statusItem: NSStatusItem!
    private var takeoverItem: NSMenuItem!
    private var accessibilityItem: NSMenuItem!
    private var loginItem: NSMenuItem!
    private var commandTabTap: CommandTabTap!
    private var retryTimer: Timer?
    private var signalSources: [DispatchSourceSignal] = []

    func applicationDidFinishLaunching(_ notification: Notification) {
        let initialEnabled = Config.isTakeoverEnabled()
        commandTabTap = CommandTabTap(enabled: initialEnabled)
        commandTabTap.itemCountProvider = { 0 }
        commandTabTap.onCommand = { _ in }

        installSignalHandlers()
        setupStatusItem()

        if initialEnabled && !commandTabTap.start() {
            requestAccessibilityPermission()
        }
        refreshMenu()
    }

    func applicationWillTerminate(_ notification: Notification) {
        retryTimer?.invalidate()
        commandTabTap?.stop()
    }

    private func installSignalHandlers() {
        for sig in [SIGTERM, SIGINT] {
            signal(sig, SIG_IGN)
            let source = DispatchSource.makeSignalSource(signal: sig, queue: .main)
            source.setEventHandler { [weak self] in
                self?.commandTabTap?.stop()
                NSApp.terminate(nil)
            }
            source.resume()
            signalSources.append(source)
        }
    }

    private func setupStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        updateStatusIcon()

        let menu = NSMenu()
        menu.delegate = self

        takeoverItem = menu.addItem(withTitle: "Take Over Command-Tab", action: #selector(toggleTakeover), keyEquivalent: "")
        takeoverItem.target = self

        accessibilityItem = menu.addItem(withTitle: "Grant Accessibility Access…", action: #selector(openAccessibilitySettings), keyEquivalent: "")
        accessibilityItem.target = self
        menu.addItem(.separator())

        loginItem = menu.addItem(withTitle: "Launch at Login", action: #selector(toggleLaunchAtLogin), keyEquivalent: "")
        loginItem.target = self
        menu.addItem(.separator())

        menu.addItem(withTitle: "Quit FindMyWindow", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        statusItem.menu = menu
    }

    private func updateStatusIcon() {
        guard let button = statusItem.button else { return }
        let enabled = Config.isTakeoverEnabled()
        let symbolName = enabled ? "macwindow.on.rectangle" : "macwindow"
        let image = NSImage(systemSymbolName: symbolName, accessibilityDescription: enabled ? "FindMyWindow" : "FindMyWindow (Off)")
        image?.isTemplate = true
        button.image = image
        button.appearsDisabled = !enabled
        button.toolTip = enabled ? "FindMyWindow — Command-Tab takeover is on" : "FindMyWindow — Command-Tab takeover is off"
    }

    private func requestAccessibilityPermission() {
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
        _ = AXIsProcessTrustedWithOptions(options)

        retryTimer?.invalidate()
        retryTimer = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] timer in
            guard let self else { timer.invalidate(); return }
            if !Config.isTakeoverEnabled() {
                timer.invalidate()
                return
            }
            if self.commandTabTap.start() {
                timer.invalidate()
                self.refreshMenu()
            }
        }
    }

    private func refreshMenu() {
        let enabled = Config.isTakeoverEnabled()
        let trusted = AXIsProcessTrusted()
        takeoverItem.state = enabled ? .on : .off
        accessibilityItem.isHidden = trusted
        loginItem.state = SMAppService.mainApp.status == .enabled ? .on : .off
        updateStatusIcon()
    }

    func menuWillOpen(_ menu: NSMenu) {
        if Config.isTakeoverEnabled() && !commandTabTap.isRunning && AXIsProcessTrusted() {
            _ = commandTabTap.start()
        }
        refreshMenu()
    }

    @objc private func toggleTakeover() {
        let next = !Config.isTakeoverEnabled()
        Config.setTakeoverEnabled(next)
        commandTabTap.setEnabled(next)
        if next && !commandTabTap.isRunning {
            requestAccessibilityPermission()
        }
        refreshMenu()
    }

    @objc private func openAccessibilitySettings() {
        let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!
        NSWorkspace.shared.open(url)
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
