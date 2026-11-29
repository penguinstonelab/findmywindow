import Foundation

var passed = 0
var failed = 0

func check(_ name: String, _ cond: Bool) {
    if cond {
        passed += 1
        print("  ok   \(name)")
    } else {
        failed += 1
        print("  FAIL \(name)")
    }
}

let suiteName = "com.penguinstone.findmywindow.tests.\(UUID().uuidString)"
let defaults = UserDefaults(suiteName: suiteName)!
defer { defaults.removePersistentDomain(forName: suiteName) }

check("takeover defaults to enabled", Config.isTakeoverEnabled(defaults: defaults) == true)
Config.setTakeoverEnabled(false, defaults: defaults)
check("takeover persists disabled state", Config.isTakeoverEnabled(defaults: defaults) == false)
Config.setTakeoverEnabled(true, defaults: defaults)
check("takeover persists re-enabled state", Config.isTakeoverEnabled(defaults: defaults) == true)

// MARK: - SwitcherStateMachine tests

do {
    let sm = SwitcherStateMachine(enabled: true)
    let cmd = KeyModifiers(command: true)
    let cmdShift = KeyModifiers(command: true, shift: true)
    let none = KeyModifiers()

    check("plain Tab passes through", sm.handleKeyDown(keyCode: KeyCode.tab, modifiers: none, itemCountProvider: { 3 }) == .passThrough)
    check("Cmd+Opt+Tab passes through", sm.handleKeyDown(keyCode: KeyCode.tab, modifiers: KeyModifiers(command: true, option: true), itemCountProvider: { 3 }) == .passThrough)
    check("Cmd+Ctrl+Tab passes through", sm.handleKeyDown(keyCode: KeyCode.tab, modifiers: KeyModifiers(command: true, control: true), itemCountProvider: { 3 }) == .passThrough)
    check("Cmd+Tab with 0 windows passes through", sm.handleKeyDown(keyCode: KeyCode.tab, modifiers: cmd, itemCountProvider: { 0 }) == .passThrough)
    check("inactive after 0 windows", !sm.isActive)

    check("Cmd+Tab opens at index 1", sm.handleKeyDown(keyCode: KeyCode.tab, modifiers: cmd, itemCountProvider: { 3 }) == .consume(.open(selectedIndex: 1)))
    check("isActive is true", sm.isActive)
    check("second Tab moves to 2", sm.handleKeyDown(keyCode: KeyCode.tab, modifiers: cmd, itemCountProvider: { 3 }) == .consume(.move(selectedIndex: 2)))
    check("third Tab wraps to 0", sm.handleKeyDown(keyCode: KeyCode.tab, modifiers: cmd, itemCountProvider: { 3 }) == .consume(.move(selectedIndex: 0)))
    check("Shift+Tab wraps back to 2", sm.handleKeyDown(keyCode: KeyCode.tab, modifiers: cmdShift, itemCountProvider: { 3 }) == .consume(.move(selectedIndex: 2)))
    check("Left arrow moves to 1", sm.handleKeyDown(keyCode: KeyCode.leftArrow, modifiers: cmd, itemCountProvider: { 3 }) == .consume(.move(selectedIndex: 1)))
    check("Right arrow moves to 2", sm.handleKeyDown(keyCode: KeyCode.rightArrow, modifiers: cmd, itemCountProvider: { 3 }) == .consume(.move(selectedIndex: 2)))
    check("Tab keyUp consumed while active", sm.handleKeyUp(keyCode: KeyCode.tab) == .consume(.none))
    check("releasing Command commits index 2", sm.handleFlagsChanged(modifiers: none) == .commit(selectedIndex: 2))
    check("inactive after commit", !sm.isActive)
    check("Tab keyUp passes through when inactive", sm.handleKeyUp(keyCode: KeyCode.tab) == .passThrough)
}

do {
    let sm = SwitcherStateMachine(enabled: true)
    let cmd = KeyModifiers(command: true)
    let cmdShift = KeyModifiers(command: true, shift: true)

    check("Cmd+Shift+Tab opens at last index", sm.handleKeyDown(keyCode: KeyCode.tab, modifiers: cmdShift, itemCountProvider: { 4 }) == .consume(.open(selectedIndex: 3)))
    check("Escape cancels switcher", sm.handleKeyDown(keyCode: KeyCode.escape, modifiers: cmd, itemCountProvider: { 4 }) == .consume(.cancel))
    check("inactive after cancel", !sm.isActive)

    check("single window opens at 0", sm.handleKeyDown(keyCode: KeyCode.tab, modifiers: cmd, itemCountProvider: { 1 }) == .consume(.open(selectedIndex: 0)))
    check("disabling mid-switch cancels", sm.setEnabled(false) == .cancel)
    check("inactive after disable", !sm.isActive)
    check("Cmd+Tab passes through when disabled", sm.handleKeyDown(keyCode: KeyCode.tab, modifiers: cmd, itemCountProvider: { 4 }) == .passThrough)
}

do {
    let sm = SwitcherStateMachine(enabled: true)
    let cmd = KeyModifiers(command: true)
    _ = sm.handleKeyDown(keyCode: KeyCode.tab, modifiers: cmd, itemCountProvider: { 3 })
    check("click commitIndex commits chosen card", sm.commitIndex(0) == .commit(selectedIndex: 0))
    check("inactive after click commit", !sm.isActive)
}

print("\n\(passed) passed, \(failed) failed")
exit(failed == 0 ? 0 : 1)
