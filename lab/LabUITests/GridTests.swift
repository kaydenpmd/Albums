import XCTest

/// Which way of building a grid the arrow keys can move through. Each kind is a page of the lab's own app, which logs where the keyboard is.
final class GridTests: LabCase {
    @MainActor
    func testGrids() {
        for kind in ["z", "a", "b", "e", "f", "c", "g", "d"] {
            let host = XCUIApplication()
            host.launchArguments = ["-grid", kind, "-UIFocusLoggingEnabled", "YES"]
            host.launch(); pause(2.5)
            let keys: [(String, XCUIKeyboardKey)] = [("tab", .tab), ("right", .rightArrow), ("right", .rightArrow)] + Array(repeating: ("down", .downArrow), count: 7) + [("left", .leftArrow), ("up", .upArrow), ("return", .return), ("tab", .tab), ("tab", .tab)]
            for (index, (name, key)) in keys.enumerated() {
                log("grid \(kind) \(index + 1) \(name)")
                host.typeKey(key, modifierFlags: []); pause(0.8)
                if [0, 2, 9, 12].contains(index) { shot("grid-\(kind)-\(index + 1)-\(name)") }
            }
            host.terminate(); pause(1)
        }
    }
}
