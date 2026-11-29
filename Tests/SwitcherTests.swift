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

print("\n\(passed) passed, \(failed) failed")
exit(failed == 0 ? 0 : 1)
