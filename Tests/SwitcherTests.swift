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

// MARK: - WindowFilter & WindowMRUTracker tests

do {
    let normalRect = CGRect(x: 0, y: 0, width: 800, height: 600)
    let tinyRect = CGRect(x: 0, y: 0, width: 40, height: 20)

    check("excludes own PID", !WindowFilter.shouldInclude(pid: 100, ownPID: 100, subrole: "AXStandardWindow", bounds: normalRect))
    check("excludes tiny windows", !WindowFilter.shouldInclude(pid: 200, ownPID: 100, subrole: "AXStandardWindow", bounds: tinyRect))
    check("excludes popovers/sheets", !WindowFilter.shouldInclude(pid: 200, ownPID: 100, subrole: "AXSystemDialog", bounds: normalRect))
    check("includes standard windows", WindowFilter.shouldInclude(pid: 200, ownPID: 100, subrole: "AXStandardWindow", bounds: normalRect))
    check("includes dialogs", WindowFilter.shouldInclude(pid: 200, ownPID: 100, subrole: "AXDialog", bounds: normalRect))
}

do {
    let rect = CGRect(x: 0, y: 0, width: 800, height: 600)
    let w1 = WindowDescriptor(windowID: 1, pid: 10, appName: "Safari", title: "Docs", isMinimized: false, bounds: rect, zIndex: 2)
    let w2 = WindowDescriptor(windowID: 2, pid: 10, appName: "Safari", title: "Mail", isMinimized: true, bounds: rect, zIndex: 5)
    let w3 = WindowDescriptor(windowID: 3, pid: 20, appName: "Notes", title: "   ", isMinimized: false, bounds: rect, zIndex: 1)

    check("displayTitle falls back to appName when blank", w3.displayTitle == "Notes")
    check("displayTitle uses window title when present", w1.displayTitle == "Docs")

    let tracker = WindowMRUTracker()
    let initialOrder = tracker.order([w1, w2, w3])
    check("unseen windows sort on-screen zIndex first then minimized", initialOrder.map(\.windowID) == [3, 1, 2])

    tracker.recordFocus(key: w2.stableKey)
    tracker.recordFocus(key: w1.stableKey)
    let afterFocus = tracker.order([w1, w2, w3])
    check("MRU puts most recent first, including minimized window", afterFocus.map(\.windowID) == [1, 2, 3])
}

// MARK: - PreviewCache & SwitcherLayout tests

do {
    let cache = PreviewCache<String>(maxEntries: 2)
    cache.store("zero", for: 0)
    check("ignores windowID 0", cache.count == 0)

    cache.store("img1", for: 101)
    cache.store("img2", for: 102)
    check("stores and retrieves cached previews", cache.image(for: 101) == "img1" && cache.image(for: 102) == "img2")

    // Evicts oldest when exceeding maxEntries
    cache.store("img3", for: 103)
    check("evicts oldest entry when over capacity", cache.image(for: 101) == nil && cache.image(for: 103) == "img3")

    // Prune keeps minimized windows whose IDs are still active, removes closed ones
    cache.prune(keeping: [102])
    check("prune keeps active/minimized window and removes closed window", cache.image(for: 102) == "img2" && cache.image(for: 103) == nil)
}

do {
    let singleRow = SwitcherLayout.compute(itemCount: 3, screenSize: CGSize(width: 1440, height: 900))
    check("3 windows fit in 1 row", singleRow.rows == 1 && singleRow.columns == 3)

    let multiRow = SwitcherLayout.compute(itemCount: 8, screenSize: CGSize(width: 1280, height: 800))
    check("8 windows wrap cleanly into 2 rows on 1280px screen", multiRow.rows == 2 && multiRow.columns < 8)
    let firstFrame = multiRow.cardFrame(at: 0, totalCount: 8)
    let secondRowFrame = multiRow.cardFrame(at: multiRow.columns, totalCount: 8)
    check("row 0 sits above row 1 in AppKit coordinates", firstFrame.minY > secondRowFrame.minY)
}

print("\n\(passed) passed, \(failed) failed")
exit(failed == 0 ? 0 : 1)
