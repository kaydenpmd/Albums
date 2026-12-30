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

    /// Three covers in one drag, in the lab's own app, in each way to give the drag its pictures (Stack.swift). The film shows what stays under the finger.
    @MainActor
    func testStack() {
        turn(.portrait)
        for kind in ["now", "all", "nil", "none", "allnil", "plain", "targets", "both", "nowm", "allm", "targetsm"] {
            let app = XCUIApplication()
            app.launchArguments = ["-stack", kind]
            app.launch(); pause(2); log("stack \(kind)")
            middle(app.descendants(matching: .any)["cover 3"].firstMatch).press(forDuration: 1, thenDragTo: springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.45, dy: 0.7)), withVelocity: .slow, thenHoldForDuration: 4)
            pause(1); app.terminate()
        }
    }

    @MainActor
    func testStackTwo() {
        turn(.portrait)
        for kind in ["viewm", "viewnilm", "touchednilm", "singlem", "singlenilm", "manym"] {
            let app = XCUIApplication()
            app.launchArguments = ["-stack", kind]
            app.launch(); pause(2); log("stack \(kind)")
            middle(app.descendants(matching: .any)["cover 3"].firstMatch).press(forDuration: 1, thenDragTo: springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.45, dy: 0.7)), withVelocity: .slow, thenHoldForDuration: 4)
            pause(1); app.terminate()
        }
    }

    /// As testDragChosen, but Albums was in the background first, where iOS empties its memory of covers. Then every album at once.
    @MainActor
    func testDragAfterBackground() {
        turn(.portrait)
        let app = library(), air = springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.45, dy: 0.7))
        XCUIDevice.shared.press(.home); pause(4); app.activate(); pause(3)
        guard let one = covers(app, 1).first else { return log("no album") }
        log("one album"); middle(one).press(forDuration: 1, thenDragTo: air, withVelocity: .slow, thenHoldForDuration: 4); pause(2)
        guard tap(["More"], in: app), tap(["Select"], in: app) else { return log("no Select") }
        let albums = covers(app, 8), chosen = [0, 4, 7].filter { $0 < albums.count }.map { albums[$0] }
        for album in chosen { album.tap(); pause(0.7) }
        guard chosen.count == 3 else { return log("not enough albums") }
        log("three chosen ones"); middle(chosen[1]).press(forDuration: 1, thenDragTo: air, withVelocity: .slow, thenHoldForDuration: 5); pause(2)
        if tap(["Select All"], in: app) {
            log("all of them"); middle(chosen[1]).press(forDuration: 1, thenDragTo: air, withVelocity: .slow, thenHoldForDuration: 5); pause(2)
        }
        app.terminate()
    }

    /// One album and then three chosen ones, held in the air over the library. The film shows them.
    @MainActor
    func testDragChosen() {
        turn(.portrait)
        let app = library(), air = springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.45, dy: 0.7))
        guard let one = covers(app, 1).first else { return log("no album") }
        log("one album"); middle(one).press(forDuration: 1, thenDragTo: air, withVelocity: .slow, thenHoldForDuration: 4); pause(2)
        if tap(["More"], in: app), tap(["Select"], in: app) {
            let albums = covers(app, 8), chosen = [0, 4, 7].filter { $0 < albums.count }.map { albums[$0] }
            for album in chosen { album.tap(); pause(0.7) }
            guard chosen.count == 3 else { return log("not enough albums") }
            log("three chosen ones"); middle(chosen[1]).press(forDuration: 1, thenDragTo: air, withVelocity: .slow, thenHoldForDuration: 5); pause(2)
            shot("chosen-after")
        }
        app.terminate()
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

    /// The albums of the library, with or without their covers.
    @MainActor
    private func albums(_ app: XCUIApplication) -> XCUIElementQuery {
        app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'album'"))
    }

    /// Albums in one window and Safari in another. A cover dropped on the wallpaper opens Safari beside Albums. Then links go from a page in Safari into the library, and a cover goes from the library onto that page. Albums' own library, with what testDragAcross added.
    @MainActor
    func testBesideSafari() {
        turn(.portrait)
        let app = XCUIApplication(bundleIdentifier: Self.bundle), safari = XCUIApplication(bundleIdentifier: "com.apple.mobilesafari")
        app.launchArguments = ["-ShareLog", "NO"]
        app.launch(); pause(4)
        resize(app, to: 0.5, 0.5); resize(app, to: 0.5, 0.5)
        let frame = app.windows.firstMatch.frame
        move(app, by: CGVector(dx: 12 - frame.minX, dy: 40 - frame.minY)); shot("beside-1-window")
        guard albums(app).count > 0 else { return log("no album to drag") }
        let right = springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.72, dy: 0.7))
        drag(from: middle(albums(app).element(boundBy: 0)), to: right, "a cover to the wallpaper"); pause(10); shot("beside-2-opened")
        write("0 http://localhost:8123/links.html", to: "switch")
        // Opening the page from outside took 28 seconds once.
        let came = safari.links["An album"].firstMatch.waitForExistence(timeout: 90); pause(3); shot("beside-3-page")
        guard came else { return log("Safari didn't open the page") }
        let window = app.windows.firstMatch.frame
        log("Albums is at \(window), Safari at \(safari.windows.firstMatch.frame), its links: \(safari.links.allElementsBoundByIndex.map { "\($0.label) \($0.frame)" })")
        for name in ["An album", "A song", "A web page"] {
            let link = safari.links[name].firstMatch
            guard link.exists else { log("no link \(name)"); continue }
            drag(from: middle(link, 0.5), to: springboard.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: window.midX, dy: window.maxY - 70)), "\(name) from Safari into the library"); pause(3)
            shot("beside-4-\(name.replacingOccurrences(of: " ", with: "-"))"); closeAlert(app)
            log("in the library: \(albumsOnScreen(app).map(\.label))")
        }
        drag(from: middle(albums(app).element(boundBy: 0)), to: right, "a cover onto Safari's page"); pause(10); shot("beside-5-in-safari")
        log("Safari's fields: \(safari.textFields.allElementsBoundByIndex.map { "\($0.label) \($0.value ?? "")" }), \(safari.buttons.matching(NSPredicate(format: "label CONTAINS 'ddress'")).allElementsBoundByIndex.map { "\($0.label) \($0.value ?? "")" })")
        app.terminate(); safari.terminate()
    }

    /// Which albums stay on the screen when a window gets narrower and wide again.
    @MainActor
    func testWindowPlace() {
        turn(.portrait)
        let app = library()
        scroll(app, by: 0.6, times: 3)
        // The corner stays above the Dock, where iPadOS doesn't let go of it.
        for (step, width) in [(1, 0.995), (2, 0.7), (3, 0.5), (4, 0.7), (5, 0.995)] {
            resize(app, to: width, 0.85)
            log("place window \(step): " + albumsOnScreen(app).map { "\($0.label.prefix(24)) \(Int($0.frame.minY))" }.joined(separator: "; "))
            shot("place-window-\(step)")
        }
        app.terminate()
    }

    /// A drag held still while the other app comes to the front, as a person brings it there with another finger. The script outside opens the app that `switch` names, after so many seconds.
    @MainActor
    private func carry(_ from: XCUICoordinate, to bundle: String, _ name: String, hold: TimeInterval = 12) {
        log("carrying \(name) to \(bundle)")
        write("4 \(bundle)", to: "switch")
        from.press(forDuration: 1, thenDragTo: springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.7)), withVelocity: .slow, thenHoldForDuration: hold)
        pause(5)
        shot("across-\(name)")
    }

    /// Two songs of one album in one drag, into a library without it and then again. The first drop adds the album, so nothing is wrong with it. An album link goes first, because the first drag after a simulator starts can be lost.
    @MainActor
    func testDropTwoSongs() {
        turn(.portrait)
        let app = XCUIApplication(bundleIdentifier: Self.bundle)
        app.launchArguments = ["-ShareLog", "NO"]
        app.launch(); pause(4)
        let bench = bench()
        for (label, name) in [("Album link", "album"), ("Two songs", "two-songs"), ("Two songs", "two-songs-again"), ("Album link", "album-again")] {
            bench.activate(); pause(2)
            // A label with a drag of UIKit's is a button to a test, and SwiftUI's is a text.
            // On a slow Mac Albums came to the front only after 12 seconds, when the drag had ended (run 52810039815).
            carry(middle(bench.descendants(matching: .any)[label].firstMatch, 0.5), to: Self.bundle, name, hold: 35)
            closeAlert(app)
            log("in the library: \(albumsOnScreen(app).map(\.label))")
        }
        bench.terminate(); app.terminate()
    }

    /// Links and text carried from the bench into Albums, and albums from Albums to the bench. Albums' own library, which starts empty.
    @MainActor
    func testDragAcross() {
        turn(.portrait)
        let app = XCUIApplication(bundleIdentifier: Self.bundle), host = "com.local.albumslabhost"
        app.launchArguments = ["-ShareLog", "NO"]
        app.launch(); pause(4)
        let bench = bench(), got = bench.staticTexts["got"].firstMatch
        for name in ["Album link", "Song link", "Text with a link", "Saved album", "Text", "Web page"] {
            bench.activate(); pause(2)
            carry(middle(bench.staticTexts[name].firstMatch, 0.5), to: Self.bundle, name.replacingOccurrences(of: " ", with: "-"))
            closeAlert(app)
            log("in the library: \(albumsOnScreen(app).map(\.label))")
        }
        app.activate(); pause(3)
        capture(app, "across-library")
        let albums = albums(app)
        guard albums.count > 0 else { return log("no album to drag out") }
        carry(middle(albums.element(boundBy: 0)), to: host, "out-one"); log("the bench got: \(got.label)")
        app.activate(); pause(2)
        if tap(["More"], in: app), tap(["Select"], in: app) {
            let count = min(albums.count, 3)
            for index in 0..<count { albums.element(boundBy: index).tap(); pause(0.7) }
            shot("across-chosen")
            carry(middle(albums.element(boundBy: count - 1)), to: host, "out-\(count)-chosen"); log("the bench got: \(got.label)")
        }
        bench.terminate(); app.terminate()
    }
}
