import XCTest

/// An iPad's keyboard and pointer in the library. Albums' log says which album the keyboard is on.
final class KeysTests: AlbumsTests {
    @MainActor
    private func press(_ app: XCUIApplication, _ tag: String, _ keys: [(String, XCUIKeyboardKey)]) {
        for (index, (name, key)) in keys.enumerated() {
            log("\(tag) \(index + 1) \(name)")
            app.typeKey(key, modifierFlags: []); pause(1)
            shot("\(tag)-\(String(format: "%02d", index + 1))-\(name)")
        }
    }

    @MainActor
    func testKeys() {
        turn(side)
        let app = library()
        press(app, "keys", [("tab", .tab), ("right", .rightArrow), ("right", .rightArrow), ("left", .leftArrow)] + Array(repeating: ("down", .downArrow), count: 11) + [("up", .upArrow), ("up", .upArrow), ("return", .return)])
        capture(app, "keys-after-return")
        app.activate(); pause(2)
        press(app, "keys-tab", [("tab", .tab), ("tab", .tab), ("tab", .tab), ("tab", .tab)])
        app.terminate()
    }

    /// Return chooses an album while the library selects.
    @MainActor
    func testKeysSelecting() {
        turn(side)
        let app = library()
        guard tap(["More"], in: app), tap(["Select"], in: app) else { return }
        press(app, "keys-select", [("tab", .tab), ("return", .return), ("right", .rightArrow), ("right", .rightArrow), ("return", .return), ("down", .downArrow), ("return", .return), ("return", .return)])
        capture(app, "keys-select-after")
        app.terminate()
    }

    /// Starts Select, and the script outside presses the keys.
    @MainActor
    func testSelectWait() {
        let app = library()
        guard tap(["More"], in: app), tap(["Select"], in: app) else { return }
        handOver("select")
        capture(app, "keys-select-after")
        app.terminate()
    }

    /// The mouse button held down on things, for a film: the bar's button, a cover, and the words under one.
    @MainActor
    func testPointerHeld() {
        let app = library()
        let albums = covers(app, 6)
        guard albums.count > 5 else { return }
        for (name, place) in [("bar", app.buttons["More"].firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))), ("cover", albums[1].coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.4))), ("words", albums[2].coordinate(withNormalizedOffset: CGVector(dx: 0.3, dy: 0.95)))] {
            log("the mouse button held on \(name)")
            place.click(forDuration: 0.4, thenDragTo: place)
            pause(1.5); shot("pointer-held-\(name)")
            if app.state != .runningForeground { app.activate(); pause(2) }
        }
        app.terminate()
    }

    @MainActor
    func testPointer() {
        turn(side)
        let app = library()
        let albums = covers(app, 6)
        guard albums.count > 5 else { return }
        shot("pointer-0-none")
        // The bar's own button shows whether the simulator draws a pointer effect at all.
        let more = app.buttons["More"].firstMatch
        for (name, element) in [("bar", more), ("cover", albums[1]), ("bar-again", more), ("another", albums[5])] {
            log("pointer over \(name)"); element.hover()
            for n in 1...3 { pause(0.15); shot("pointer-over-\(name)-\(n)") }
        }
        albums[5].coordinate(withNormalizedOffset: CGVector(dx: 0.4, dy: 0.95)).hover(); pause(1.5); shot("pointer-3-artist")
        albums[5].rightClick(); pause(1.8); capture(app, "pointer-4-secondary-click")
        app.typeKey(.escape, modifierFlags: []); pause(1.5)
        shot("pointer-5-closed")
        if tap(["More"], in: app), tap(["Select"], in: app) {
            covers(app, 1).first?.tap(); pause(1)
            covers(app, 1).first?.hover(); pause(1.5); shot("pointer-6-chosen")
        }
        app.terminate()
    }
}
