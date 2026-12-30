import XCTest

/// Albums dragged inside the library, out of it and into it, on an iPad with windows. The bench is the lab's own app (Host) in a small window over Albums.
final class DragTests: AlbumsTests {
    @MainActor
    private func drag(from: XCUICoordinate, to: XCUICoordinate, _ name: String) {
        log("dragging: \(name)")
        from.press(forDuration: 1, thenDragTo: to, withVelocity: .slow, thenHoldForDuration: 1.5)
        pause(3)
    }

    @MainActor
    private func middle(_ element: XCUIElement, _ y: CGFloat = 0.4) -> XCUICoordinate {
        element.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: y))
    }

    /// The library doesn't take its own albums back.
    @MainActor
    func testOwnDrag() {
        let app = library()
        let albums = covers(app, 6)
        guard albums.count > 5 else { return }
        drag(from: middle(albums[0]), to: middle(albums[5]), "a cover onto another one")
        capture(app, "drag-own")
        log("albums on screen after it: \(albumsOnScreen(app).count)")
        app.terminate()
    }

    // MARK: - With the search field, in one window

    @MainActor
    private func type(_ text: String, in app: XCUIApplication) -> XCUIElement {
        let field = app.searchFields.firstMatch
        field.tap(); pause(1)
        field.typeKey("a", modifierFlags: .command); pause(0.3)
        field.typeText(text); pause(1)
        field.typeKey("a", modifierFlags: .command); pause(0.7)
        return field
    }

    /// Text dragged from the search field into the library: a link adds its album, the same one again and other text say why not. Albums' own library, without -demoAlbumIDs.
    @MainActor
    func testDropText() {
        let app = XCUIApplication(bundleIdentifier: Self.bundle)
        app.launchArguments = ["-ShareLog", "NO"]
        app.launch(); pause(4)
        capture(app, "drop-0-empty")
        let place = app.windows.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.45, dy: 0.62))
        for (index, text) in ["https://music.apple.com/us/album/1452859406", "https://music.apple.com/us/album/1452859406", "Just words", "Listen: https://music.apple.com/us/album/1440881047?i=1440881710"].enumerated() {
            let field = type(text, in: app)
            log("dragging '\(text)' from \(field.frame)")
            field.coordinate(withNormalizedOffset: CGVector(dx: 0.35, dy: 0.5)).press(forDuration: 1.2, thenDragTo: place, withVelocity: .slow, thenHoldForDuration: 1)
            pause(3)
            let alert = app.alerts.firstMatch
            log("after it: " + (alert.exists ? "alert '\(alert.label)' \(alert.staticTexts.allElementsBoundByIndex.map(\.label)) \(alert.buttons.allElementsBoundByIndex.map(\.label))" : "no alert") + ", the field says '\(field.value ?? "")'")
            shot("drop-\(index + 1)")
            if alert.exists { alert.buttons.firstMatch.tap(); pause(1) }
        }
        if app.buttons["Clear text"].firstMatch.exists { app.buttons["Clear text"].firstMatch.tap(); pause(1.5) }
        capture(app, "drop-5-after")
        app.terminate()
    }

    /// Covers dragged into the search field, which takes a link as text: one album, and then three chosen ones.
    @MainActor
    func testDragToField() {
        let app = library()
        let field = app.searchFields.firstMatch
        guard let one = covers(app, 2).last else { return }
        drag(from: middle(one), to: middle(field, 0.5), "'\(one.label)' to the search field")
        capture(app, "drag-field-one"); log("the field says '\(field.value ?? "")'")
        app.terminate(); pause(1)
        let again = library()
        if tap(["More"], in: again), tap(["Select"], in: again) {
            let albums = covers(again, 6)
            for album in albums.prefix(3) { album.tap(); pause(0.7) }
            again.searchFields.firstMatch.tap(); pause(1)
            drag(from: middle(albums[1]), to: middle(again.searchFields.firstMatch, 0.5), "three chosen ones to the search field")
            capture(again, "drag-field-three"); log("the field says '\(again.searchFields.firstMatch.value ?? "")'")
        }
        again.terminate()
    }

    // MARK: - With another app's window

    @MainActor
    private func move(_ app: XCUIApplication, by offset: CGVector) {
        let frame = app.windows.firstMatch.frame
        let grip = springboard.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: frame.midX, dy: frame.minY + 8))
        grip.press(forDuration: 0.3, thenDragTo: grip.withOffset(offset), withVelocity: .slow, thenHoldForDuration: 0.4)
        pause(2)
        log("moved a window from \(frame) to \(app.windows.firstMatch.frame)")
    }

    /// Opens an app with its icon in the Dock, which puts its window beside the ones that are there. `launch` shows it alone.
    @MainActor
    private func openFromDock(_ name: String) -> Bool {
        let icons = springboard.icons.matching(NSPredicate(format: "label == %@", name)).allElementsBoundByIndex
        log("icons named \(name): \(icons.map { "\($0.frame) \($0.isHittable)" })")
        guard let icon = icons.filter(\.isHittable).max(by: { $0.frame.minY < $1.frame.minY }) else { return false }
        icon.tap(); pause(4)
        return true
    }

    /// A cover dragged out of the library's window onto the Home Screen behind it, where iPadOS opens a link in a window of its own.
    @MainActor
    func testDragToHomeScreen() {
        turn(.landscapeLeft)
        let app = library()
        resize(app, to: 0.5, 0.9); resize(app, to: 0.5, 0.9)
        let frame = app.windows.firstMatch.frame
        move(app, by: CGVector(dx: 12 - frame.minX, dy: 0))
        shot("home-1-window")
        guard let cover = covers(app).last else { return }
        log("dragging '\(cover.label)'")
        drag(from: middle(cover), to: springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5)), "a cover to the Home Screen")
        pause(6); shot("home-2-dropped"); pause(8); shot("home-3-later")
        turn(.portrait)
    }

    /// Albums in one window and the bench in another, both on the screen: links and text from the bench into the library, and a cover from the library to the bench.
    @MainActor
    func testTwoWindows() {
        turn(.landscapeLeft)
        let app = library()
        resize(app, to: 0.5, 0.9); resize(app, to: 0.5, 0.9); shot("windows-1-albums")
        let bench = XCUIApplication()
        bench.launchArguments = ["-bench", "YES"]
        bench.launch(); pause(3)
        resize(bench, to: 0.34, 0.7); resize(bench, to: 0.34, 0.7)
        move(bench, by: CGVector(dx: 12 - bench.windows.firstMatch.frame.minX, dy: 0)); shot("windows-2-bench")
        guard openFromDock("Albums") else { log("no Albums in the Dock"); return }
        shot("windows-3-both")
        let screen = springboard.frame.width
        if app.windows.firstMatch.frame.width > screen * 0.62 { resize(app, to: 0.97, 0.9); shot("windows-4-smaller") }
        move(app, by: CGVector(dx: screen - 12 - app.windows.firstMatch.frame.maxX, dy: 0)); shot("windows-5-placed")
        log("the bench is at \(bench.windows.firstMatch.frame) and Albums at \(app.windows.firstMatch.frame)")
        for name in ["Song link", "Text with a link", "Text", "Saved album"] {
            let item = bench.staticTexts[name].firstMatch
            guard item.exists, let target = covers(app).last else { log("no \(name), or no cover"); continue }
            drag(from: middle(item, 0.5), to: middle(target), "\(name) onto the library"); pause(2)
            shot("windows-drop-\(name.replacingOccurrences(of: " ", with: "-"))")
            let close = app.alerts.buttons.firstMatch
            if close.exists { log("alert '\(app.alerts.firstMatch.label)' \(app.alerts.staticTexts.allElementsBoundByIndex.map(\.label))"); close.tap(); pause(1) }
        }
        if let cover = covers(app).last {
            log("dragging '\(cover.label)' to the bench")
            drag(from: middle(cover), to: middle(bench.staticTexts["got"].firstMatch, 0.5), "a cover to the bench")
            shot("windows-out-one"); log("the bench got: \(bench.staticTexts["got"].firstMatch.label)")
        }
        if tap(["More"], in: app), tap(["Select"], in: app) {
            let albums = covers(app, 6)
            for album in albums.prefix(3) { album.tap(); pause(0.7) }
            if albums.count > 2 {
                drag(from: middle(albums[1]), to: middle(bench.staticTexts["got"].firstMatch, 0.5), "three chosen ones to the bench")
                shot("windows-out-three"); log("the bench got: \(bench.staticTexts["got"].firstMatch.label)")
            }
        }
        bench.terminate(); app.terminate()
        turn(.portrait)
    }
}
