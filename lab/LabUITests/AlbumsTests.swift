import XCTest

/// Albums' own screens, in the released app and in the one with the approved changes. The suffix ends in -now or -new.
class AlbumsTests: LabCase {
    static let bundle = "com.local.albums"

    /// Opens the library with albums from Apple's catalog and waits until every cover on screen shows.
    @MainActor
    func library(_ albums: String? = nil) -> XCUIApplication {
        let app = XCUIApplication(bundleIdentifier: Self.bundle)
        app.launchArguments = ["-ShareLog", "NO", "-UIFocusLoggingEnabled", "YES", "-demoAlbumIDs", albums ?? environment["LAB_ALBUMS"] ?? ""]
        // The lab's own library, which presses keys from inside the app (labkeys.m).
        if let inside = environment["LAB_INSERT"], !inside.isEmpty { app.launchEnvironment = ["DYLD_INSERT_LIBRARIES": inside, "LAB_KEYS": environment["LAB_KEYS"] ?? ""] }
        app.launch()
        waitForCovers(app)
        return app
    }

    /// The albums in the page's part of the tree that are on the screen.
    @MainActor
    func albumsOnScreen(_ app: XCUIApplication) -> [any XCUIElementSnapshot] {
        let all = elements(app)
        guard let page = all.first(where: { $0.elementType == .window })?.frame else { return [] }
        return all.filter { $0.elementType == .button && $0.identifier.hasPrefix("album") && $0.frame.intersects(page) }
    }

    @MainActor
    func waitForCovers(_ app: XCUIApplication, wait: TimeInterval = 60) {
        let deadline = Date().addingTimeInterval(wait)
        _ = app.buttons.matching(identifier: "album with cover").firstMatch.waitForExistence(timeout: wait)
        while Date() < deadline {
            if !albumsOnScreen(app).contains(where: { $0.identifier != "album with cover" }) { break }
            pause(0.5)
        }
        pause(1)
        log("covers on screen: " + albumsOnScreen(app).map { "'\($0.label)' \($0.frame)" }.joined(separator: "; "))
    }

    /// Touches and holds an album, and chooses Delete from Library in its menu.
    @MainActor
    private func askToDelete(_ album: XCUIElement, in app: XCUIApplication, _ name: String) -> Bool {
        log("touching and holding '\(album.label)' at \(album.frame)")
        album.press(forDuration: 1.2)
        pause(1.5)
        guard tap(["Delete from Library"], in: app, wait: 4) else { capture(app, "\(name)-no-menu"); return false }
        capture(app, name)
        return true
    }

    /// The question before a delete, in the first row, on the right and in the last row. The last one deletes.
    @MainActor
    func testQuestion() {
        let app = library()
        capture(app, "library")
        let first = covers(app)
        for (index, name) in [(0, "question-first"), (1, "question-second")] where first.count > index {
            if askToDelete(first[index], in: app, name) { dismissQuestion(app) }
        }
        for _ in 0..<8 { app.swipeUp(velocity: .fast) }
        pause(1); waitForCovers(app)
        capture(app, "library-end")
        if let last = covers(app).last {
            let label = last.label
            if askToDelete(last, in: app, "question-last") {
                tap(["Delete Album"], in: app, wait: 2)
                capture(app, "question-last-deleted")
                log("'\(label)' is \(app.buttons[label].exists ? "still there" : "gone")")
            }
        }
        app.terminate()
    }

    /// The X that empties a field, in Add Album and in the search field.
    @MainActor
    func testFields() {
        let app = library()
        guard tap(["Add Album"], in: app) else { return }
        let field = app.textFields.firstMatch
        guard field.waitForExistence(timeout: 5) else { log("no field"); return }
        // A new simulator's keyboard shows a tip in place of its keys.
        tap(["Continue"], in: app, wait: 1)
        capture(app, "add-empty")
        field.typeText("https://music.apple.com/us/album/1440881047"); pause(1)
        capture(app, "add-typed")
        log("buttons in the field: " + field.buttons.allElementsBoundByIndex.map { "'\($0.label)' \($0.frame)" }.joined(separator: "; "))
        if tap(["Clear text"], in: app, wait: 1) {
            capture(app, "add-cleared")
            log("the field says '\(field.value as? String ?? "")'")
        }
        tap(["Close"], in: app)
        let search = app.searchFields.firstMatch
        if !search.exists || !search.isHittable { app.swipeDown(velocity: .slow); pause(1) }
        guard search.exists else { log("no search field"); return }
        search.tap(); pause(1.5)
        capture(app, "search-focused")
        search.typeText("octane"); pause(1)
        capture(app, "search-typing")
        search.typeText("\n"); pause(1)
        capture(app, "search-returned")
        app.terminate()
    }

    /// The menu's card and the grid with a long title and an explicit one.
    @MainActor
    func testCard() {
        let app = library("577740831,1651945753,1753900450,1440881047,1871258329,1710637196")
        capture(app, "library-long")
        let first = covers(app)
        guard let long = first.first else { return }
        long.press(forDuration: 1.2); pause(2)
        capture(app, "card-long")
        // Whether the rest of a menu that's longer than the screen can be reached.
        let window = app.windows.firstMatch
        window.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.85)).press(forDuration: 0.05, thenDragTo: window.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.35)), withVelocity: .slow, thenHoldForDuration: 0.1)
        pause(1.5)
        capture(app, "card-long-dragged")
        tapAt(app, 0.01, 0.5)
        for _ in 0..<4 where app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'The Melodic Blue'")).firstMatch.isHittable == false {
            app.swipeUp(velocity: .slow); pause(1)
        }
        waitForCovers(app)
        let explicit = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'The Melodic Blue'")).firstMatch
        guard explicit.exists, explicit.isHittable else { log("no explicit album"); return }
        explicit.press(forDuration: 1.2); pause(2)
        capture(app, "card-explicit")
        tapAt(app, 0.01, 0.5)
        app.terminate()
    }

    /// Scrolls a whole library, for the memory it takes.
    @MainActor
    func testScroll() {
        let app = library()
        for _ in 0..<14 { app.swipeUp(velocity: .default); pause(1.2) }
        waitForCovers(app)
        pause(3)
        app.terminate()
    }

    /// What a person sees and what VoiceOver hears while the library selects.
    @MainActor
    private func logSelecting(_ app: XCUIApplication, _ moment: String) {
        let all = elements(app)
        let bar = ["Select All", "Deselect All", "Done", "Share", "Delete", "More", "Add Album"].compactMap { name -> String? in
            guard let button = all.first(where: { $0.elementType == .button && $0.label == name }) else { return nil }
            return "\(name) \(button.isEnabled ? "on" : "off") at \(button.frame)"
        }
        let title = all.filter { $0.elementType == .staticText && ($0.label == "Albums" || $0.label.contains("Select")) }.map(\.label)
        let albums = albumsOnScreen(app)
        log("\(moment): the bars have \(bar.joined(separator: ", ")); the title is \(title); chosen: \(albums.filter(\.isSelected).map(\.label)); not chosen: \(albums.filter { !$0.isSelected }.count)")
    }

    /// Opens the menu and chooses Select.
    @MainActor
    private func startSelecting(_ app: XCUIApplication, menu: String = "select-1-menu") -> Bool {
        guard tap(["More"], in: app) else { return false }
        capture(app, menu)
        return tap(["Select"], in: app)
    }

    /// Select, step by step: the menu, nothing chosen, two chosen, a touch and hold, Share, all chosen, a search, the question, a delete and the way out.
    @MainActor
    func testSelect() {
        let app = library()
        let before = app.buttons.matching(identifier: "album with cover").count
        guard startSelecting(app) else { return }
        capture(app, "select-2-none"); logSelecting(app, "nothing chosen")
        let albums = covers(app, 4)
        guard albums.count > 3 else { return }
        albums[0].tap(); pause(1)
        capture(app, "select-3-one"); logSelecting(app, "one chosen")
        albums[1].tap(); pause(1)
        capture(app, "select-3-two"); logSelecting(app, "two chosen")
        albums[1].tap(); pause(1); logSelecting(app, "the second one tapped again")
        albums[1].tap(); pause(1)
        for (index, name) in [(0, "chosen"), (2, "other")] {
            albums[index].press(forDuration: 1.2); pause(2)
            capture(app, "select-4-held-\(name)")
            tapAt(app, 0.01, 0.5)
            logSelecting(app, "after a hold on the \(name) one")
        }
        if tap(["Share"], in: app) {
            pause(2)
            capture(app, "select-5-share")
            log("the share sheet has: " + app.otherElements.matching(NSPredicate(format: "identifier CONTAINS 'ctivity' OR label CONTAINS 'ink'")).allElementsBoundByIndex.prefix(12).map { "'\($0.identifier)' '\($0.label)'" }.joined(separator: "; "))
            if !tap(["Close"], in: app, wait: 2) { tapAt(app, 0.5, 0.1) }
            logSelecting(app, "after Share")
        }
        if tap(["Select All"], in: app) {
            capture(app, "select-6-all"); logSelecting(app, "all chosen")
            tap(["Deselect All"], in: app); logSelecting(app, "none again")
            albums[0].tap(); pause(1)
        }
        // A search while selecting: what it hides stays chosen.
        let search = app.searchFields.firstMatch
        if !search.exists || !search.isHittable { app.swipeDown(velocity: .slow); pause(1) }
        if search.exists, search.isHittable {
            search.tap(); pause(1); search.typeText("newjeans"); pause(1.5)
            covers(app, 1).first?.tap(); pause(1)
            capture(app, "select-7-search"); logSelecting(app, "one more chosen in a search")
            tap(["Clear text"], in: app, wait: 1)
            // On an iPad the field in the bar gives the keyboard back by itself then.
            if search.value(forKey: "hasKeyboardFocus") as? Bool == true { search.typeText("\n"); pause(1) }
            tap(["Cancel", "Close"], in: app, wait: 1)
            capture(app, "select-7-search-over"); logSelecting(app, "the search over")
        }
        if tap(["Delete"], in: app) {
            capture(app, "select-8-question")
            dismissQuestion(app)
            logSelecting(app, "the question dismissed")
            tap(["Delete"], in: app)
            tap(["Delete 2 Albums"], in: app)
            capture(app, "select-9-deleted"); logSelecting(app, "after the delete")
            log("albums on the page: \(before) before, \(app.buttons.matching(identifier: "album with cover").count) after")
        }
        // The way out, and a tap that opens the album again.
        if app.buttons["More"].firstMatch.isHittable, startSelecting(app, menu: "select-9-menu") {
            covers(app, 1).first?.tap(); pause(1)
            tap(["Done"], in: app)
            capture(app, "select-10-out"); logSelecting(app, "out")
            covers(app, 1).first?.tap(); pause(4)
            shot("select-11-opened")
        }
        app.terminate()
    }

    /// Select's four pictures, the last row and the way out, at the text size and contrast that's set.
    @MainActor
    func testSelectPictures() {
        let app = library()
        guard startSelecting(app) else { return }
        capture(app, "select-2-none"); logSelecting(app, "nothing chosen")
        for album in covers(app, 2) { album.tap(); pause(1) }
        capture(app, "select-3-two"); logSelecting(app, "two chosen")
        if tap(["Delete"], in: app) {
            capture(app, "select-8-question")
            dismissQuestion(app)
        }
        for _ in 0..<8 { app.swipeUp(velocity: .fast) }
        pause(1)
        capture(app, "select-end")
        tap(["Done"], in: app)
        for _ in 0..<8 { app.swipeDown(velocity: .fast) }
        pause(1)
        capture(app, "select-out"); logSelecting(app, "out")
        app.terminate()
    }

    /// Two deletes and the way out in a small library, for a recording of the screen: two of three albums through the bar, and the last one through its own menu while the library selects.
    @MainActor
    func testDeletes() {
        let app = library("6766353206,1871258329,1753900450")
        guard startSelecting(app, menu: "delete-1-menu") else { return }
        for album in covers(app, 2) { album.tap(); pause(0.7) }
        tap(["Delete"], in: app)
        tap(["Delete 2 Albums"], in: app)
        capture(app, "delete-2-one-left"); logSelecting(app, "one left")
        if startSelecting(app, menu: "delete-3-menu"), let last = covers(app, 1).first, askToDelete(last, in: app, "delete-4-question") {
            tap(["Delete Album"], in: app)
            capture(app, "delete-5-empty"); logSelecting(app, "none left")
        }
        app.terminate()
    }

    /// The page before, during and after a touch and hold, for the strip of the search field that two earlier labs had under the title.
    @MainActor
    func testStrip() {
        let app = library()
        let field = { let search = app.searchFields.firstMatch; return search.exists ? "\(search.frame)" : "none" }
        capture(app, "strip-1-before"); log("the search field before: \(field())")
        covers(app).first?.press(forDuration: 1.2); pause(2)
        capture(app, "strip-2-held"); log("the search field with the menu open: \(field())")
        tapAt(app, 0.9, 0.95)
        capture(app, "strip-3-after"); log("the search field after: \(field())")
        app.terminate()
    }

    /// The menu of the released app, for Select's pictures.
    @MainActor
    func testMenu() {
        let app = library()
        guard tap(["More"], in: app) else { return }
        capture(app, "select-1-menu")
        app.terminate()
    }

    /// The line about a link that didn't work: where it is with the keyboard up and down, and what touching and holding it does.
    @MainActor
    func testProblem() {
        let app = library()
        guard tap(["Add Album"], in: app) else { return }
        let field = app.textFields.firstMatch
        guard field.waitForExistence(timeout: 5) else { log("no field"); return }
        tap(["Continue"], in: app, wait: 1)
        field.typeText("https://example.com/album"); pause(1)
        app.navigationBars.buttons["Done"].firstMatch.tap(); pause(1.5)
        capture(app, "problem-keyboard")
        field.typeText("\n"); pause(1.5)
        capture(app, "problem")
        let line = app.staticTexts["Enter a link to an album or song in Apple Music."].firstMatch
        for _ in 0..<3 where !line.isHittable { app.swipeUp(velocity: .slow); pause(1) }
        log("the line is at \(line.exists ? line.frame : .zero), hittable \(line.exists && line.isHittable)")
        capture(app, "problem-line")
        guard line.exists else { return }
        line.press(forDuration: 1.5); pause(1.5)
        capture(app, "problem-menu")
        tap(["Copy"], in: app)
        app.terminate()
    }

    /// Titles in Arabic, in the grid and on the menu's card.
    @MainActor
    func testArabic() {
        let app = library("1775965914,1775963102,1599547861,1714508504,1440881047,577740831")
        capture(app, "arabic")
        covers(app).first?.press(forDuration: 1.2); pause(2)
        capture(app, "arabic-card")
        app.terminate()
    }

    /// Whether Add Album on the empty library and Paste take a tap in 44 pt.
    @MainActor
    func testHitRegions() throws {
        let app = XCUIApplication(bundleIdentifier: Self.bundle)
        app.launchArguments = ["-ShareLog", "NO"]
        app.launch(); pause(3)
        for (name, open) in [("empty", false), ("add", true)] {
            if open { tap(["Add Album"], in: app) }
            capture(app, "hit-\(name)")
            log("\(name) buttons: " + app.buttons.allElementsBoundByIndex.filter(\.exists).map { "'\($0.label)' \($0.frame)" }.joined(separator: "; "))
            try app.performAccessibilityAudit(for: .hitRegion) { issue in
                self.log("\(name) hit region: \(issue.compactDescription) \(issue.element.map { "'\($0.label)' \($0.frame)" } ?? "")")
                return true
            }
        }
        app.terminate()
    }
}
