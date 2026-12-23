import XCTest

/// LAB (log-sharing-lab, Dec 23, 2026): never merged. Photographs Albums' Log Sharing question as it comes up after an install, over the whole screen, and Albums' page in the Settings app with its Share Log with Developer switch and Version, in dark mode, for the owner. It is Ammy's lab test of the same name, with Albums' library in place of Ammy's session. testShare presses Share with Developer and leaves Albums for the Home Screen, which makes it try to send its log to an address that answers nothing, so the log stays on the simulator for log-sharing-lab.yml to copy. testDontShare presses Don't Share.
final class LogSharingTests: XCTestCase {
    private let environment = ProcessInfo.processInfo.environment
    private var outDir: URL { environment["LISTING_OUT"].map { URL(filePath: $0) } ?? .temporaryDirectory }

    private static let albums = "com.local.albums"

    override func setUp() {
        continueAfterFailure = true
    }

    /// Adds a line to log.txt, which every test of the run adds to.
    private func log(_ line: String) {
        print("[log-sharing] \(line)")
        let text = Date.now.formatted(Date.ISO8601FormatStyle(includingFractionalSeconds: true)) + " " + line + "\n"
        let url = outDir.appending(path: "log.txt")
        if let handle = try? FileHandle(forWritingTo: url) {
            _ = try? handle.seekToEnd()
            try? handle.write(contentsOf: Data(text.utf8))
            try? handle.close()
        } else {
            try? text.write(to: url, atomically: true, encoding: .utf8)
        }
    }

    /// A picture of the screen and the app's accessibility tree, under one name.
    @MainActor
    private func capture(_ app: XCUIApplication, _ name: String) {
        let data = XCUIScreen.main.screenshot().pngRepresentation
        try? data.write(to: outDir.appending(path: name + ".png"))
        try? app.debugDescription.write(to: outDir.appending(path: name + "__tree.txt"), atomically: true, encoding: .utf8)
        log("picture \(name)")
    }

    /// Albums with a few of the listing's albums, and an address for its log that answers nothing.
    @MainActor
    private func launchAlbums() -> XCUIApplication {
        let ids = environment["LISTING_ALBUMS"] ?? ""
        let app = XCUIApplication(bundleIdentifier: Self.albums)
        app.launchArguments = ["-demoAlbumIDs", ids, "-labLogReceiver", "https://127.0.0.1:9"]
        app.launch()
        _ = app.wait(for: .runningForeground, timeout: 20)
        log("launched with \(app.launchArguments)")
        return app
    }

    /// Waits for the question, and logs where its parts are.
    @MainActor
    private func showsQuestion(_ app: XCUIApplication) -> Bool {
        let title = app.navigationBars["Log Sharing"].firstMatch
        guard title.waitForExistence(timeout: 20) else {
            capture(app, "no-page")
            XCTFail("no Log Sharing page in 20 s")
            return false
        }
        // The page's rise and the large title settle.
        Thread.sleep(forTimeInterval: 1.5)
        log("window \(app.windows.firstMatch.frame)")
        log("title \(title.frame)")
        for label in ["Share with Developer", "Don’t Share"] {
            let button = app.buttons[label].firstMatch
            log("\(label): " + (button.exists ? "\(button.frame) hittable \(button.isHittable)" : "missing"))
        }
        let text = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Help improve'")).firstMatch
        log("text: " + (text.exists ? "\(text.frame)" : "missing"))
        return true
    }

    @MainActor
    private func press(_ app: XCUIApplication, _ label: String) {
        let button = app.buttons[label].firstMatch
        guard button.waitForExistence(timeout: 5) else {
            XCTFail("no \(label) button")
            return
        }
        button.tap()
        log("pressed \(label)")
    }

    /// Albums' page in the Settings app, under Apps, photographed as `name`.
    @MainActor
    private func photographSettings(_ name: String) {
        let settings = XCUIApplication(bundleIdentifier: "com.apple.Preferences")
        settings.launch()
        defer { settings.terminate() }
        let labeled = { (label: String) in settings.descendants(matching: .any).matching(NSPredicate(format: "label == %@", label)).firstMatch }
        let list = [settings.collectionViews.firstMatch, settings.tables.firstMatch].first(where: \.exists) ?? settings
        let apps = labeled("Apps")
        var swipes = 0
        while !(apps.exists && apps.isHittable) && swipes < 8 {
            list.swipeUp()
            swipes += 1
        }
        guard apps.exists && apps.isHittable else {
            capture(settings, name + "-no-apps")
            XCTFail("Settings has no Apps row after \(swipes) swipes")
            return
        }
        apps.tap()
        let albums = labeled("Albums")
        guard albums.waitForExistence(timeout: 5) else {
            capture(settings, name + "-no-albums")
            XCTFail("Apps has no Albums")
            return
        }
        albums.tap()
        let toggle = settings.switches["Share Log with Developer"].firstMatch
        guard toggle.waitForExistence(timeout: 5) else {
            capture(settings, name + "-no-switch")
            XCTFail("Albums' page in Settings has no Share Log with Developer")
            return
        }
        Thread.sleep(forTimeInterval: 1)
        let version = labeled("Version")
        log("Share Log with Developer is \(toggle.value ?? "unknown"), \(toggle.frame); Version is \(version.exists ? "\(version.frame), value \(version.value ?? "none")" : "missing")")
        capture(settings, name)
    }

    /// The question, Share with Developer, a try at sending the log as Albums leaves the screen, and the switch.
    @MainActor
    func testShare() {
        let app = launchAlbums()
        guard showsQuestion(app) else { return }
        capture(app, "page")
        press(app, "Share with Developer")
        Thread.sleep(forTimeInterval: 5)
        capture(app, "after-share")
        // Leaving the screen tries to send the log, in the few seconds iOS gives.
        XCUIDevice.shared.press(.home)
        log("pressed Home")
        Thread.sleep(forTimeInterval: 8)
        photographSettings("settings-on")
    }

    /// The question and Don't Share, and the switch it leaves off.
    @MainActor
    func testDontShare() {
        let app = launchAlbums()
        guard showsQuestion(app) else { return }
        press(app, "Don’t Share")
        Thread.sleep(forTimeInterval: 3)
        capture(app, "after-dont-share")
        XCUIDevice.shared.press(.home)
        log("pressed Home")
        Thread.sleep(forTimeInterval: 5)
        photographSettings("settings-off")
    }
}
