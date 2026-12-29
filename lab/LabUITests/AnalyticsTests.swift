import XCTest

/// The App Analytics page of Albums and of Ammy as it comes up after an install, the switch Share App Analytics on each app's page in Settings, an iPad's keys while the page is up, and what the shared log leaves out. From Ammy's branch app-analytics-lab, Dec 26, 2026.
final class AnalyticsTests: LabCase {
    private var appName: String { environment["LAB_APP"] ?? "Albums" }
    private func file(_ what: String) -> String { "\(appName.lowercased())-\(what)" }

    @MainActor
    private func launch(_ arguments: [String] = []) -> XCUIApplication {
        let app = XCUIApplication(bundleIdentifier: "com.local." + appName.lowercased())
        app.launchArguments = arguments
        app.launch()
        return app
    }

    /// Waits for the page, photographs it once its icon is drawn, and logs where its parts are.
    @MainActor
    private func page(_ app: XCUIApplication, _ what: String) -> Bool {
        let title = app.staticTexts["App Analytics"].firstMatch
        guard title.waitForExistence(timeout: 30) else {
            capture(app, file(what + "-missing"))
            XCTFail("no App Analytics page")
            return false
        }
        pause(3)
        capture(app, file(what))
        log("\(appName): window \(app.windows.firstMatch.frame), title \(title.frame)")
        let text = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Help Kayden'")).firstMatch
        log("\(appName): text \(text.exists ? "\(text.frame) '\(text.label)'" : "missing")")
        for label in ["Share with Kayden", "Don’t Share"] {
            let button = app.buttons[label].firstMatch
            log("\(appName): \(label) \(button.exists ? "\(button.frame) hittable \(button.isHittable)" : "missing")")
        }
        return true
    }

    /// The app's page in the Settings app, under Apps. Gives its switch.
    @MainActor
    private func openSettings(_ settings: XCUIApplication) -> XCUIElement? {
        settings.terminate()
        settings.launch()
        let labeled = { (label: String) in settings.descendants(matching: .any).matching(NSPredicate(format: "label == %@", label)).firstMatch }
        // On an iPad the rows are in the sidebar, which a swipe in the middle of the screen doesn't scroll.
        let sidebar = [settings.collectionViews.firstMatch, settings.tables.firstMatch].first(where: \.exists) ?? settings
        let apps = labeled("Apps")
        var swipes = 0
        while !(apps.exists && apps.isHittable) && swipes < 8 { sidebar.swipeUp(); swipes += 1 }
        guard apps.exists, apps.isHittable else { capture(settings, file("no-apps")); XCTFail("no Apps row"); return nil }
        apps.tap()
        let row = labeled(appName)
        log("the list of apps came: \(labeled("Calendar").waitForExistence(timeout: 90))")
        for _ in 0..<8 where !(row.exists && row.isHittable && row.frame.maxY < settings.frame.maxY - 90) { settings.swipeUp(velocity: 700) }
        guard row.exists else { capture(settings, file("no-row")); XCTFail("no \(appName) row"); return nil }
        row.tap()
        let toggle = settings.switches["Share App Analytics"].firstMatch
        guard toggle.waitForExistence(timeout: 8) else { capture(settings, file("no-switch")); XCTFail("no Share App Analytics"); return nil }
        pause(1.2)
        return toggle
    }

    @MainActor
    private func flip(_ toggle: XCUIElement) {
        let before = toggle.value as? String
        toggle.coordinate(withNormalizedOffset: CGVector(dx: 0.92, dy: 0.5)).tap()
        pause(1.5)
        log("\(appName): switch \(before ?? "?") -> \(toggle.value as? String ?? "?")")
    }

    /// The page, Share with Kayden, the switch on, the switch turned off, and the app again.
    @MainActor
    func testShare() {
        let app = launch()
        guard page(app, "page") else { return }
        app.buttons["Share with Kayden"].firstMatch.tap()
        log("\(appName): pressed Share with Kayden")
        if !answerSystemQuestion(["Allow", "OK"], wait: 4) { log("\(appName): iOS asks nothing after the page") }
        pause(1.5)
        capture(app, file("after-share"))
        XCUIDevice.shared.press(.home)
        pause(2)
        let settings = XCUIApplication(bundleIdentifier: "com.apple.Preferences")
        guard let toggle = openSettings(settings) else { return }
        log("\(appName): the switch after Share with Kayden is \(toggle.value ?? "?") at \(toggle.frame)")
        capture(settings, file("settings-on"))
        flip(toggle)
        capture(settings, file("settings-off"))
        app.activate()
        pause(3)
        log("\(appName): the page again after the switch: \(app.staticTexts["App Analytics"].exists)")
        settings.terminate()
        app.terminate()
    }

    /// Share with Kayden and nothing else, so that the app keeps the shared log for the share extension.
    @MainActor
    func testYes() {
        let app = launch()
        guard page(app, "page-yes") else { return }
        app.buttons["Share with Kayden"].firstMatch.tap()
        pause(2)
        XCUIDevice.shared.press(.home)
        pause(3)
        app.terminate()
    }

    /// Don't Share, and a second start, which doesn't ask.
    @MainActor
    func testDontShare() {
        let app = launch()
        guard page(app, "page-2") else { return }
        app.buttons["Don’t Share"].firstMatch.tap()
        pause(1.5)
        app.terminate()
        app.launch()
        pause(3)
        log("\(appName): the page at the second start: \(app.staticTexts["App Analytics"].exists)")
        capture(app, file("second-start"))
        app.terminate()
    }

    @MainActor
    private func hasKeyboard(_ field: XCUIElement) -> Bool {
        field.exists && (field.value(forKey: "hasKeyboardFocus") as? Bool ?? false)
    }

    /// Command-N and Command-F while the page is up, and Command-N after its answer.
    @MainActor
    func testKeysBehindPage() {
        let app = launch(["-demoAlbumIDs", environment["LAB_ALBUMS"] ?? ""])
        guard page(app, "keys-page") else { return }
        for key in ["n", "f"] {
            app.typeKey(key, modifierFlags: .command); pause(2)
            log("Command-\(key.uppercased()) with the page up: Add Album is \(app.navigationBars["Add Album"].exists ? "open" : "closed"), the search field \(hasKeyboard(app.searchFields.firstMatch) ? "has" : "doesn't have") the keyboard, the page is \(app.buttons["Share with Kayden"].firstMatch.isHittable ? "up" : "covered or gone")")
            capture(app, "keys-behind-\(key)")
        }
        let answer = app.buttons["Don’t Share"].firstMatch
        guard answer.exists, answer.isHittable else { log("Don't Share is out of reach"); app.terminate(); return }
        answer.tap(); pause(2)
        app.typeKey("f", modifierFlags: .command); pause(2)
        log("Command-F after the answer: the search field \(hasKeyboard(app.searchFields.firstMatch) ? "has" : "doesn't have") the keyboard")
        capture(app, "keys-after-f")
        app.typeKey("n", modifierFlags: .command); pause(2)
        log("Command-N after the answer: Add Album is \(app.navigationBars["Add Album"].exists ? "open" : "closed")")
        capture(app, "keys-after-n")
        app.terminate()
    }

    /// Uses the library after a yes, so that the shared log has something to leave out: covers, a search, a link typed in Add Album, a menu, a delete and a selection. The script then keeps the app's own log and the shared one, side by side.
    @MainActor
    func testLeavesOut() {
        let app = launch(["-demoAlbumIDs", environment["LAB_ALBUMS"] ?? ""])
        guard page(app, "page-3") else { return }
        app.buttons["Share with Kayden"].firstMatch.tap()
        log("a cover came: \(app.buttons.matching(identifier: "album with cover").firstMatch.waitForExistence(timeout: 90))")
        pause(8)
        let search = app.searchFields.firstMatch
        if !search.exists || !search.isHittable { app.swipeDown(velocity: .slow); pause(1) }
        if search.exists {
            search.tap(); pause(1); tap(["Continue"], in: app, wait: 1); search.typeText("octane"); pause(1.5)
            tap(["Clear text"], in: app, wait: 1); tap(["Cancel", "Close"], in: app, wait: 1)
        }
        if tap(["Add Album"], in: app) {
            let field = app.textFields.firstMatch
            if field.waitForExistence(timeout: 5) {
                field.typeText("https://example.com/secret-album"); pause(1)
                app.navigationBars.buttons["Done"].firstMatch.tap(); pause(2)
            }
            tap(["Close"], in: app)
        }
        if let album = covers(app, 1).first {
            album.press(forDuration: 1.2); pause(1.5)
            if tap(["Delete from Library"], in: app, wait: 4) { tap(["Delete Album"], in: app) }
        }
        if tap(["More"], in: app), tap(["Select"], in: app) {
            for album in covers(app, 2) { album.tap(); pause(0.7) }
            tap(["Done"], in: app)
        }
        covers(app, 1).first?.tap(); pause(4)
        XCUIDevice.shared.press(.home)
        pause(3)
        app.activate()
        pause(3)
        XCUIDevice.shared.press(.home)
        pause(3)
        app.terminate()
    }
}
