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

    @MainActor
    private func bench() -> XCUIApplication {
        let bench = XCUIApplication()
        bench.launchArguments = ["-bench", "YES"]
        bench.launch(); pause(3)
        for _ in 0..<2 where bench.windows.firstMatch.frame.width > 500 { resize(bench, to: 0.42, 0.52) }
        capture(bench, "bench")
        return bench
    }

    /// Links and text from another app's window into the library.
    @MainActor
    func testDropIn() {
        let app = library()
        let host = bench()
        let place = springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.78, dy: 0.72))
        for name in ["Album link", "Song link", "Text with a link", "Saved album", "Web page", "Text"] {
            let item = host.staticTexts[name].firstMatch
            guard item.exists else { log("no \(name)"); continue }
            drag(from: middle(item, 0.5), to: place, name)
            let alert = app.alerts.firstMatch
            log("after '\(name)': \(app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'album'")).count) albums, " + (alert.exists ? "alert '\(alert.label)' \(alert.staticTexts.allElementsBoundByIndex.map(\.label))" : "no alert"))
            shot("drop-\(name.replacingOccurrences(of: " ", with: "-"))")
            if alert.exists { alert.buttons.firstMatch.tap(); pause(1); host.activate(); pause(1.5) }
        }
        app.activate(); pause(2)
        capture(app, "drop-after")
        host.terminate(); app.terminate()
    }

    /// One album and then three chosen ones into another app.
    @MainActor
    func testDragOut() {
        let app = library()
        let host = bench()
        let got = host.staticTexts["got"].firstMatch
        let onScreen = { app.buttons.matching(identifier: "album with cover").allElementsBoundByIndex.filter { $0.frame.minX > 450 } }
        guard let one = onScreen().first else { log("no cover beside the bench"); return }
        drag(from: middle(one), to: middle(got, 0.5), "'\(one.label)' to the bench")
        capture(host, "drag-out-one"); log("the bench got: \(got.label)")
        app.activate(); pause(2)
        if tap(["More"], in: app), tap(["Select"], in: app) {
            for album in onScreen().prefix(3) { album.tap(); pause(0.7) }
            host.activate(); pause(2)
            if let chosen = onScreen().first(where: { $0.isSelected }) {
                drag(from: middle(chosen), to: middle(got, 0.5), "three chosen ones to the bench")
                capture(host, "drag-out-three"); log("the bench got: \(got.label)")
            }
        }
        host.terminate(); app.terminate()
    }
}
