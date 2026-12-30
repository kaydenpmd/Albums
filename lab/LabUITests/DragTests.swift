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
        func icon() -> XCUIElement? {
            springboard.icons.matching(NSPredicate(format: "label == %@", name)).allElementsBoundByIndex.filter(\.isHittable).max { $0.frame.minY < $1.frame.minY }
        }
        if icon() == nil {
            // A short swipe up from the bottom edge shows the Dock over an app.
            springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.999))
                .press(forDuration: 0.05, thenDragTo: springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.93)), withVelocity: .slow, thenHoldForDuration: 0.3)
            pause(1.5)
        }
        shot("dock-\(name)")
        log("icons: \(springboard.icons.allElementsBoundByIndex.map { "\($0.label) \($0.frame) \($0.isHittable)" })")
        guard let icon = icon() else { return false }
        icon.tap(); pause(4)
        return true
    }

    /// A cover dragged out of the library's window onto the Home Screen behind it, where iPadOS opens a link in a window of its own.
    @MainActor
    func testDragToHomeScreen() {
        turn(.portrait)
        let app = library()
        resize(app, to: 0.5, 0.5); resize(app, to: 0.5, 0.5)
        let frame = app.windows.firstMatch.frame
        move(app, by: CGVector(dx: 12 - frame.minX, dy: 40 - frame.minY))
        shot("home-1-window")
        guard let cover = covers(app).first else { return }
        log("dragging '\(cover.label)' at \(cover.frame), the Home Screen is \(springboard.frame)")
        drag(from: middle(cover), to: springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.7, dy: 0.8)), "a cover to the Home Screen")
        pause(6); shot("home-2-dropped"); pause(8); shot("home-3-later")
    }

    @MainActor
    private func bench() -> XCUIApplication {
        let bench = XCUIApplication()
        bench.launchArguments = ["-bench", "YES"]
        bench.launch(); pause(3)
        return bench
    }

    @MainActor
    private func closeAlert(_ app: XCUIApplication) {
        let alert = app.alerts.firstMatch
        guard alert.exists else { return log("no alert") }
        log("alert \(alert.staticTexts.allElementsBoundByIndex.map(\.label)) \(alert.buttons.allElementsBoundByIndex.map(\.label))")
        alert.buttons.firstMatch.tap(); pause(1)
    }

    /// Albums in one window and the bench in another, both on the screen: links and text from the bench into the library, and a cover from the library to the bench.
    @MainActor
    func testTwoWindows() {
        turn(.portrait)
        let app = library(), width = springboard.frame.width
        resize(app, to: 0.48, 0.6); resize(app, to: 0.48, 0.6)
        move(app, by: CGVector(dx: 8 - app.windows.firstMatch.frame.minX, dy: 40 - app.windows.firstMatch.frame.minY)); shot("windows-1-albums")
        let bench = bench()
        resize(bench, to: 0.48, 0.6); resize(bench, to: 0.48, 0.6)
        move(bench, by: CGVector(dx: width - 8 - bench.windows.firstMatch.frame.maxX, dy: 40 - bench.windows.firstMatch.frame.minY)); shot("windows-2-bench")
        if !openFromDock("Albums") {
            log("no Albums in the Dock"); app.activate(); pause(3)
        }
        shot("windows-3-both")
        log("the bench is at \(bench.windows.firstMatch.frame) and Albums at \(app.windows.firstMatch.frame)")
        for name in ["Song link", "Text"] {
            let item = bench.staticTexts[name].firstMatch
            guard item.exists, let target = covers(app).last else { log("no \(name), or no cover"); continue }
            drag(from: middle(item, 0.5), to: middle(target), "\(name) onto the library"); pause(2)
            shot("windows-drop-\(name.replacingOccurrences(of: " ", with: "-"))"); closeAlert(app)
        }
        if let cover = covers(app).first {
            log("dragging '\(cover.label)' to the bench")
            drag(from: middle(cover), to: middle(bench.staticTexts["got"].firstMatch, 0.5), "a cover to the bench")
            shot("windows-out-one"); log("the bench got: \(bench.staticTexts["got"].firstMatch.label)")
        }
        bench.terminate(); app.terminate()
    }

    /// A drag held still while the other app comes to the front, as a person brings it there with another finger. The script outside opens the app that `switch` names, after so many seconds.
    @MainActor
    private func carry(_ from: XCUICoordinate, to bundle: String, _ name: String) {
        log("carrying \(name) to \(bundle)")
        write("4 \(bundle)", to: "switch")
        from.press(forDuration: 1, thenDragTo: springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.7)), withVelocity: .slow, thenHoldForDuration: 8)
        pause(5)
        shot("across-\(name)")
    }

    /// Links and text carried from the bench into Albums, and albums from Albums to the bench. Albums' own library, which starts empty.
    @MainActor
    func testDragAcross() {
        turn(.portrait)
        let app = XCUIApplication(bundleIdentifier: Self.bundle), host = "com.local.albumslabhost"
        app.launchArguments = ["-ShareLog", "NO"]
        app.launch(); pause(4)
        let bench = bench(), got = bench.staticTexts["got"].firstMatch
        for name in ["Album link", "Song link", "Text with a link", "Text", "Saved album"] {
            bench.activate(); pause(2)
            carry(middle(bench.staticTexts[name].firstMatch, 0.5), to: Self.bundle, name.replacingOccurrences(of: " ", with: "-"))
            closeAlert(app)
            log("in the library: \(albumsOnScreen(app).map(\.label))")
        }
        app.activate(); pause(3)
        capture(app, "across-library")
        let albums = app.buttons.matching(identifier: "album")
        guard albums.count > 0 else { return log("no album to drag out") }
        carry(middle(albums.element(boundBy: 0)), to: host, "out-one"); log("the bench got: \(got.label)")
        app.activate(); pause(2)
        if tap(["More"], in: app), tap(["Select"], in: app) {
            for index in 0..<min(albums.count, 3) { albums.element(boundBy: index).tap(); pause(0.7) }
            shot("across-chosen")
            carry(middle(albums.element(boundBy: 1)), to: host, "out-three"); log("the bench got: \(got.label)")
        }
        bench.terminate(); app.terminate()
    }
}
