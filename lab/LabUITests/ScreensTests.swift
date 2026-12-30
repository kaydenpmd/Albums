import XCTest

/// Every screen of Albums with the device held as LAB_SIDE says, for what turning breaks and for what it leaves alone.
final class ScreensTests: AlbumsTests {
    @MainActor
    private func toTop(_ app: XCUIApplication) {
        scroll(app, by: -0.6, times: 3)
    }

    /// The first page and the empty library of a new install, upright and on both sides.
    @MainActor
    func testFirst() {
        let sides: [(String, UIDeviceOrientation)] = side == .portrait ? [("portrait", .portrait)] : [("portrait", .portrait), ("left", .landscapeLeft), ("right", .landscapeRight), ("portrait-again", .portrait)]
        turn(.portrait)
        let app = XCUIApplication(bundleIdentifier: Self.bundle)
        app.launch()
        _ = app.buttons["Don’t Share"].firstMatch.waitForExistence(timeout: 20)
        pause(2)
        for (name, to) in sides {
            turn(to)
            capture(app, "page-\(name)")
            log("page \(name): " + elements(app).filter { [.button, .staticText].contains($0.elementType) }.map { "'\($0.label.prefix(40))' \($0.frame)" }.joined(separator: "; "))
        }
        turn(side)
        for _ in 0..<4 where !(app.buttons["Don’t Share"].firstMatch.exists && app.buttons["Don’t Share"].firstMatch.isHittable) { scroll(app, by: 0.4) }
        capture(app, "page-buttons")
        tap(["Don’t Share"], in: app)
        pause(1)
        for (name, to) in sides {
            turn(to)
            capture(app, "empty-\(name)")
        }
        turn(.portrait)
        app.terminate()
    }

    @MainActor
    private func question(_ album: XCUIElement, in app: XCUIApplication, _ name: String) {
        log("touching and holding '\(album.label)' at \(album.frame)")
        album.press(forDuration: 1.2); pause(1.8)
        capture(app, "card-\(name)")
        guard tap(["Delete from Library"], in: app, wait: 4) else { return }
        capture(app, "question-\(name)")
        dismissQuestion(app)
    }

    @MainActor
    func testScreens() {
        turn(.portrait)
        let app = library()
        turn(side)
        waitForCovers(app)
        capture(app, "library")
        scroll(app, by: 0.5)
        capture(app, "library-scrolled")
        toTop(app)
        if tap(["More"], in: app) { capture(app, "menu"); tapAt(app, 0.3, 0.95) }
        if let first = covers(app, 1).first { question(first, in: app, "first") }
        if let right = covers(app).max(by: { $0.frame.minX - $0.frame.minY < $1.frame.minX - $1.frame.minY }) { question(right, in: app, "right") }

        // Search
        let search = app.searchFields.firstMatch
        if !search.exists || !search.isHittable { scroll(app, by: -0.4) }
        log("the search field is \(search.exists ? "\(search.frame), \(search.isHittable ? "in reach" : "hidden")" : "missing")")
        if !(search.exists && search.isHittable) { tap(["Search", "Find in Albums"], in: app, wait: 1) }
        if search.exists, search.isHittable {
            capture(app, "search")
            search.tap(); pause(1.5)
            tap(["Continue"], in: app, wait: 1)
            search.typeText("a"); pause(1.5)
            capture(app, "search-typing")
            search.typeText("\n"); pause(1.5)
            capture(app, "search-returned")
            tap(["Cancel", "Close"], in: app, wait: 1)
        }
        toTop(app)

        // Select
        if tap(["More"], in: app), tap(["Select"], in: app) {
            for album in covers(app, 2) { album.tap(); pause(0.7) }
            capture(app, "selecting")
            if tap(["Delete"], in: app) { capture(app, "selecting-question"); dismissQuestion(app) }
            tap(["Done"], in: app)
        }

        // Add Album
        if tap(["Add Album"], in: app) {
            let field = app.textFields.firstMatch
            _ = field.waitForExistence(timeout: 5)
            tap(["Continue"], in: app, wait: 1)
            capture(app, "add")
            field.typeText("https://example.com/album"); pause(1)
            capture(app, "add-typed")
            field.typeText("\n"); pause(1.8)
            capture(app, "add-problem")
            tap(["Close"], in: app)
        }

        // The end of the library
        scroll(app, by: 0.6, times: 12)
        waitForCovers(app)
        capture(app, "end")
        if let last = covers(app).last { question(last, in: app, "last") }
        turn(.portrait)
        app.terminate()
    }

    /// The library alone, for the other side of the phone.
    @MainActor
    func testLibrary() {
        turn(.portrait)
        let app = library()
        turn(side)
        waitForCovers(app)
        capture(app, "library")
        if tap(["Add Album"], in: app) { tap(["Continue"], in: app, wait: 1); capture(app, "add"); tap(["Close"], in: app) }
        turn(.portrait)
        app.terminate()
    }

    /// Which albums are on the screen before and after a turn: a little way down, in the middle and at the end, and two turns in a row.
    @MainActor
    func testPlace() {
        turn(.portrait)
        let app = library()
        for (name, times) in [("little", 1), ("middle", 3), ("end", 14)] {
            scroll(app, by: 0.6, times: times)
            for (step, way) in [(1, UIDeviceOrientation.portrait), (2, .landscapeLeft), (3, .portrait), (4, .landscapeRight), (5, .landscapeLeft), (6, .portrait)] {
                if step > 1 { turn(way) }
                log("place \(name) \(step): " + albumsOnScreen(app).map { "\($0.label.prefix(24)) \(Int($0.frame.minY))" }.joined(separator: "; "))
                shot("place-\(name)-\(step)")
            }
            toTop(app)
        }
        app.terminate()
    }

    /// What else moves the page, in a long library: an album added while the page is at its top and further down, and, after a turn, a tap on the status bar, the middle album deleted, another sort and a search. SIDE none leaves the turns out, for the released app.
    @MainActor
    func testPlaceChanges() {
        turn(.portrait)
        let app = library(), turns = environment["LAB_SIDE"] != "none"
        func say(_ moment: String) { log("changes \(moment): " + albumsOnScreen(app).map { "\($0.label.prefix(24)) \(Int($0.frame.minY))" }.joined(separator: "; ")); shot("changes-\(moment)") }
        func add(_ album: String) {
            guard tap(["Add Album"], in: app) else { return log("no Add Album") }
            let field = app.textFields.firstMatch; _ = field.waitForExistence(timeout: 5)
            tap(["Continue"], in: app, wait: 1)
            field.typeText("https://music.apple.com/us/album/\(album)"); pause(1)
            app.navigationBars.buttons["Done"].firstMatch.tap(); pause(8)
            if tap(["Close"], in: app, wait: 1) { log("Add Album was still open") }
        }
        /// From the tree's own frames, because XCUITest stops at an album that has no point to touch.
        func middle() -> (any XCUIElementSnapshot)? {
            let page = app.windows.firstMatch.frame
            return albumsOnScreen(app).min { abs($0.frame.midY - page.midY) < abs($1.frame.midY - page.midY) }
        }
        say("01-top"); add("1652998965"); say("02-added")
        scroll(app, by: 0.6, times: 3); say("03-middle"); add("1658584952"); say("04-added-further-down")
        if turns {
            turn(.landscapeLeft); say("05-left"); turn(.portrait); say("06-portrait")
            app.windows.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.2, dy: 0.012)).tap(); pause(2.5); say("07-status-bar")
            turn(.landscapeLeft); say("08-left"); turn(.portrait); say("09-portrait")
            scroll(app, by: 0.3, times: 1); say("09a-little"); turn(.landscapeLeft); say("09b-left"); turn(.portrait); say("09c-portrait")
            scroll(app, by: 0.6, times: 3); say("10-middle"); turn(.landscapeLeft); say("11-left")
        }
        if let album = middle() {
            log("changes deletes \(album.label.prefix(24))")
            app.buttons.matching(NSPredicate(format: "label == %@", album.label)).firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.3)).press(forDuration: 1.2); pause(1.5)
            tap(["Delete from Library"], in: app); tap(["Delete Album"], in: app); pause(1); say("12-deleted")
        }
        if turns { turn(.portrait); say("13-portrait"); turn(.landscapeLeft); say("14-left"); scroll(app, by: 0.5, times: 1); say("14a-scrolled"); turn(.portrait); say("14b-portrait"); turn(.landscapeLeft); say("14c-left") }
        add("1703356590"); say("15-added")
        if tap(["More"], in: app) { tap(["Title"], in: app); pause(1); say("16-by-title") }
        if turns { turn(.portrait); say("17-portrait"); turn(.landscapeLeft); say("18-left") }
        let search = app.searchFields.firstMatch
        if !search.exists || !search.isHittable { app.swipeDown(velocity: .slow); pause(1); app.swipeDown(velocity: .slow); pause(1) }
        if search.exists, search.isHittable {
            search.tap(); pause(1); search.typeText("a"); pause(1.5); say("19-search")
            if turns { search.typeText("\n"); pause(1); turn(.portrait); say("20-search-portrait") }
        }
        app.terminate()
    }

    /// What's open while the device turns: a scrolled library, what's typed, a menu, a question and what's chosen.
    @MainActor
    func testTurning() {
        turn(.portrait)
        let app = library()
        scroll(app, by: 0.5, times: 3)
        capture(app, "turn-scrolled-1-portrait")
        turn(.landscapeLeft); capture(app, "turn-scrolled-2-left")
        turn(.portrait); capture(app, "turn-scrolled-3-portrait")
        toTop(app)
        if tap(["Add Album"], in: app) {
            let field = app.textFields.firstMatch
            _ = field.waitForExistence(timeout: 5)
            tap(["Continue"], in: app, wait: 1)
            field.typeText("https://example.com/album"); pause(1)
            turn(.landscapeRight)
            capture(app, "turn-add-right")
            log("the field says '\(field.value as? String ?? "")'")
            turn(.portrait)
            capture(app, "turn-add-portrait")
            log("the field says '\(field.value as? String ?? "")'")
            tap(["Close"], in: app)
        }
        if let first = covers(app, 1).first {
            first.press(forDuration: 1.2); pause(1.5)
            turn(.landscapeLeft)
            capture(app, "turn-menu-left")
            if app.buttons["Delete from Library"].firstMatch.exists { tapAt(app, 0.01, 0.95) }
            turn(.portrait)
        }
        if let first = covers(app, 1).first {
            first.press(forDuration: 1.2); pause(1.5)
            if tap(["Delete from Library"], in: app, wait: 4) {
                turn(.landscapeLeft)
                capture(app, "turn-question-left")
                if app.buttons["Delete Album"].firstMatch.exists { dismissQuestion(app) }
                turn(.portrait)
            }
        }
        if tap(["More"], in: app), tap(["Select"], in: app) {
            for album in covers(app, 2) { album.tap(); pause(0.7) }
            turn(.landscapeLeft)
            capture(app, "turn-selecting-left")
            turn(.portrait)
            capture(app, "turn-selecting-portrait")
        }
        app.terminate()
    }

    /// A search stays when the iPhone turns, with the keyboard up and with it down.
    @MainActor
    func testSearchTurn() {
        turn(.portrait)
        let app = library(), search = app.searchFields.firstMatch
        func say(_ name: String) {
            capture(app, "searched-\(name)")
            let field = search.exists ? "'\(search.value as? String ?? "")' at \(search.frame)" : "missing"
            log("searched \(name): the field is \(field), and the page has \(albumsOnScreen(app).map(\.label))")
        }
        if !search.exists || !search.isHittable { scroll(app, by: -0.4) }
        guard search.exists, search.isHittable else { return log("no search field") }
        search.tap(); pause(1.5); tap(["Continue"], in: app, wait: 1)
        search.typeText("don"); pause(1.5); say("1-portrait")
        turn(.landscapeLeft); say("2-left")
        turn(.portrait); say("3-portrait")
        search.typeText("\n"); pause(1.5); say("4-portrait")
        turn(.landscapeRight); say("5-right")
        turn(.portrait); say("6-portrait")
        tap(["Cancel", "Close"], in: app, wait: 2); pause(1); say("7-closed")
        app.terminate()
    }
}
