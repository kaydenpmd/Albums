import UIKit
import XCTest

/// LAB (look-audit, Dec 18, 2026): never merged. Photographs Albums' screens and Apple's for the look audit of Albums, as Ammy's lab (Ammy's branch look-audit) did for Ammy.
///
/// Albums' screens, each from a fresh launch:
/// - `testEmpty`: the library with nothing in it, as a new install opens.
/// - `testLibrary`: the library while it shows the albums of the listing's pictures (Albums/DemoLibrary.swift), first while they wait for their details and then with every cover on screen; the search field in its drawer, focused, and with no results; the page scrolled; the "…" menu; the long-press menu, the question before Delete and the share sheet; Add Album, and its message for a link it can't read.
/// - `testLibraryTop`: the library alone, for the simulators that need only it.
/// - `testTextSizes`: the library at the largest of the five ordinary text sizes and at the third of the five larger accessibility sizes.
/// - `testShareExtension`: Safari's share sheet on an album's page, then Albums' share extension, and Reminders' for comparison. The workflow opens the page in Safari first.
///
/// Apple's screens: `testSettings` (Settings' first page), `testFiles` (Recents, its "…" menu, Browse and a long-press menu), `testCreationSheets` (Contacts' New Contact, Calendar's new event and Reminders' new list) and `testPhotos` (its grid, its albums, a long-press menu and the question before Delete). `testFullScreenApps` sets an iPad to Full Screen Apps first, as the listing's pictures do.
///
/// The Host app's own pages (lab/Host/HostApp.swift): `testMargins` (the system's margins as UIKit and SwiftUI give them, a grouped list, and an album's two lines with the Footnote style's three leadings) and `testSheetButtons` (a sheet like Add Album with its bar buttons four ways).
///
/// The third run's: `testAddAlbum` (Albums' own Add Album as it opens on a phone) and `testFixes` (the audit's proposed fixes as the Host app draws them).
///
/// The workflow runs each test in dark mode and in light, and says which in LAB_SUFFIX. It passes the catalog IDs of the albums to show in LAB_ALBUMS. Everything goes to LAB_OUT: a picture per step, each screen's accessibility tree, and a log of every step (seconds since 1970).
final class ScreenshotTests: XCTestCase {
    private let environment = ProcessInfo.processInfo.environment
    private var outDir: String { environment["LAB_OUT"] ?? NSTemporaryDirectory() }
    private var suffix: String { environment["LAB_SUFFIX"] ?? "" }
    private var albumIDs: String { environment["LAB_ALBUMS"] ?? "" }
    private var installed: Set<String> {
        Set((environment["LAB_APPS"] ?? "").split(separator: ",").map(String.init))
    }
    private var lines: [String] = []
    private var logName = "log.txt"

    private static let albums = "com.local.albums"
    /// The largest of the five ordinary text sizes, and the third of the five larger accessibility sizes.
    private static let textSizes = [("UICTContentSizeCategoryXXXL", "xxxl"), ("UICTContentSizeCategoryAccessibilityXL", "ax3")]
    private static let refusals = ["Don’t Allow", "Don't Allow", "Not Now"]
    /// AlbumGridButton's identifiers, in Albums/AlbumGridItem.swift: an album waiting for its details, one that has them, and one that shows its cover.
    private static let cellIdentifiers = ["album waiting", "album", "album with cover"]

    override func setUp() {
        continueAfterFailure = true
    }

    private func now() -> String { String(format: "%.3f", Date().timeIntervalSince1970) }

    private func write(_ text: String, to name: String) {
        try? text.write(toFile: (outDir as NSString).appendingPathComponent(name), atomically: true, encoding: .utf8)
    }

    private func log(_ line: String) {
        lines.append("\(now()) \(line)")
        print("[lab] \(line)")
        write(lines.joined(separator: "\n") + "\n", to: logName)
    }

    @MainActor
    private func shot(_ name: String) {
        let data = XCUIScreen.main.screenshot().pngRepresentation
        try? data.write(to: URL(fileURLWithPath: outDir).appendingPathComponent(name + suffix + ".png"))
        log("shot \(name)")
    }

    /// A picture of the screen and the app's accessibility tree, under one name.
    @MainActor
    private func capture(_ app: XCUIApplication, _ name: String) {
        shot(name)
        write(app.debugDescription, to: name + suffix + "__tree.txt")
    }

    /// One slow drag up the middle of the screen, so the page rests where the finger lifts.
    @MainActor
    private func scrollUp(_ app: XCUIApplication) {
        drag(app, from: 0.7, to: 0.25)
    }

    @MainActor
    private func scrollDown(_ app: XCUIApplication) {
        drag(app, from: 0.3, to: 0.75)
    }

    @MainActor
    private func drag(_ app: XCUIApplication, from: CGFloat, to: CGFloat) {
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: from))
            .press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: to)),
                   withVelocity: .slow, thenHoldForDuration: 0.3)
        Thread.sleep(forTimeInterval: 1.5)
    }

    /// Taps where nothing is, to close a menu, a popover or a dialog. A menu takes the tap that closes it, so nothing under it is pressed.
    @MainActor
    private func tapOutside(_ app: XCUIApplication, _ point: CGVector = CGVector(dx: 0.94, dy: 0.97)) {
        log("tapping outside at \(point)")
        app.coordinate(withNormalizedOffset: point).tap()
        Thread.sleep(forTimeInterval: 1.5)
    }

    /// Closes a popover, such as iOS 27.2's question before a delete, which has no Cancel (run 50257416426). The tap lands at the end of the screen away from the popover's own `button`, on the region XCUITest calls PopoverDismissRegion, because a tap inside the popover keeps it up.
    @MainActor
    private func dismissPopover(_ app: XCUIApplication, awayFrom button: XCUIElement) {
        let y: CGFloat = button.exists && button.frame.midY > app.frame.midY ? 0.12 : 0.92
        log("closing the popover with a tap at y \(y), dismiss region \(app.otherElements["PopoverDismissRegion"].exists ? "present" : "missing")")
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: y)).tap()
        Thread.sleep(forTimeInterval: 1.5)
        log("after the tap the dismiss region is \(app.otherElements["PopoverDismissRegion"].exists ? "still there" : "gone")")
    }

    /// Taps a text field and types into it, because a field that a page focuses as it opens may still have no keyboard focus in the test (run 50257416426).
    @MainActor
    private func typeInField(_ text: String, in app: XCUIApplication) {
        let field = app.textFields.firstMatch
        guard field.waitForExistence(timeout: 3) else {
            log("no text field to type '\(text)' into")
            return
        }
        field.tap()
        Thread.sleep(forTimeInterval: 1)
        field.typeText(text)
        log("typed '\(text)'")
        Thread.sleep(forTimeInterval: 1)
    }

    /// Answers the system question on screen with the first of `answers` it offers, if one comes within `wait` seconds, and photographs it first when `name` is given. False when none came.
    @MainActor
    @discardableResult
    private func answerSystemQuestion(_ answers: [String], wait: TimeInterval, photograph name: String? = nil) -> Bool {
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let alert = springboard.alerts.firstMatch
        guard alert.waitForExistence(timeout: wait) else { return false }
        log("system question '\(alert.label)'")
        if let name {
            Thread.sleep(forTimeInterval: 0.5)
            shot(name)
            write(springboard.debugDescription, to: name + suffix + "__tree.txt")
        }
        for answer in answers {
            let button = alert.buttons[answer].firstMatch
            if button.exists {
                button.tap()
                log("answered '\(answer)'")
                Thread.sleep(forTimeInterval: 1.5)
                return true
            }
        }
        log("the system question has none of \(answers)")
        return false
    }

    /// Taps the first of these buttons on screen, by label or identifier, without scrolling. False when none comes within `wait` seconds.
    @MainActor
    @discardableResult
    private func tapFirst(_ names: [String], in app: XCUIApplication, wait: TimeInterval = 3) -> Bool {
        let deadline = Date().addingTimeInterval(wait)
        repeat {
            for name in names {
                let button = app.buttons.matching(NSPredicate(format: "label == %@ OR identifier == %@", name, name)).firstMatch
                if button.exists && button.isHittable {
                    log("tapping '\(name)' at \(button.frame)")
                    button.tap()
                    Thread.sleep(forTimeInterval: 2.5)
                    return true
                }
            }
            Thread.sleep(forTimeInterval: 0.5)
        } while Date() < deadline
        log("none of \(names) to tap")
        return false
    }

    /// Taps the first button, cell or text whose label starts with `label`, scrolling down the page to find it unless `scroll` is false, as in a menu that a drag would close. False when it never turns up.
    @MainActor
    @discardableResult
    private func tapLabel(_ label: String, in app: XCUIApplication, scroll: Bool = true) -> Bool {
        let predicate = NSPredicate(format: "label BEGINSWITH %@", label)
        for _ in 0..<(scroll ? 6 : 1) {
            for query in [app.buttons, app.cells, app.staticTexts] {
                let match = query.matching(predicate).firstMatch
                if match.exists && match.isHittable {
                    log("tapping '\(match.label)' at \(match.frame)")
                    match.tap()
                    Thread.sleep(forTimeInterval: 2.5)
                    return true
                }
            }
            if scroll { scrollUp(app) }
        }
        log("no '\(label)' to tap")
        return false
    }

    /// Presses and holds an element, for its long-press menu.
    @MainActor
    private func longPress(_ element: XCUIElement, _ what: String) {
        log("pressing \(what) '\(element.label)' at \(element.frame)")
        element.press(forDuration: 1.2)
        Thread.sleep(forTimeInterval: 2)
    }

    // MARK: Albums

    /// Launches Albums, with the listing's albums in a library of their own when `demo` is true, and at a larger text size when one is given.
    @MainActor
    private func launchAlbums(demo: Bool, textSize: String? = nil) -> XCUIApplication {
        let app = XCUIApplication(bundleIdentifier: Self.albums)
        app.launchArguments = demo ? ["-demoAlbumIDs", albumIDs] : []
        if let textSize { app.launchArguments += ["-UIPreferredContentSizeCategoryName", textSize] }
        app.launch()
        _ = app.wait(for: .runningForeground, timeout: 20)
        log("launched Albums, demo \(demo), \(albumIDs.split(separator: ",").count) albums, text size \(textSize ?? "default")")
        Thread.sleep(forTimeInterval: 1.5)
        return app
    }

    /// The identifiers of the album cells at least partly on screen, from one snapshot of the app's accessibility tree. The grid also makes a few cells below the screen's edge, which this leaves out. The same as the listing pictures' cellsOnScreen.
    @MainActor
    private func cellsOnScreen(_ app: XCUIApplication) -> [String] {
        guard let root = try? app.snapshot() else { return [] }
        var cells: [String] = []
        var unvisited = [root]
        while let element = unvisited.popLast() {
            unvisited.append(contentsOf: element.children)
            guard Self.cellIdentifiers.contains(element.identifier), element.frame.intersects(root.frame) else { continue }
            cells.append(element.identifier)
        }
        return cells
    }

    /// Waits until every album on screen shows its cover, for at most `limit` seconds. Apple's lookups allow about 20 a minute, so while an album on screen waits for its details, it goes to the Home Screen and back every 90 s, and Albums asks again, as the listing pictures' test does. False when time ran out.
    @MainActor
    @discardableResult
    private func waitForCovers(_ app: XCUIApplication, limit: TimeInterval = 300) -> Bool {
        let start = Date()
        var lastAsked = start
        var reported = ""
        while true {
            let cells = cellsOnScreen(app)
            let waiting = cells.filter { $0 == "album waiting" }.count
            let covers = cells.filter { $0 == "album with cover" }.count
            let state = "\(cells.count) albums on screen, \(waiting) waiting for details, \(covers) with covers"
            if state != reported {
                log(state)
                reported = state
            }
            if !cells.isEmpty, covers == cells.count {
                // A cell's identifier changes just after its cover is drawn, and 2 s more lets the screen settle.
                Thread.sleep(forTimeInterval: 2)
                return true
            }
            if Date().timeIntervalSince(start) > limit {
                log("not every album on screen showed its cover in \(Int(limit)) s")
                return false
            }
            if waiting > 0, Date().timeIntervalSince(lastAsked) > 90 {
                log("to the Home Screen and back, so Albums asks again about the albums still waiting")
                XCUIDevice.shared.press(.home)
                Thread.sleep(forTimeInterval: 2)
                app.activate()
                _ = app.wait(for: .runningForeground, timeout: 20)
                lastAsked = Date()
            }
            Thread.sleep(forTimeInterval: 2)
        }
    }

    /// The first album's cell, whatever its state.
    @MainActor
    private func firstAlbum(_ app: XCUIApplication) -> XCUIElement? {
        let cell = app.buttons.matching(NSPredicate(format: "identifier IN %@", Self.cellIdentifiers)).firstMatch
        guard cell.waitForExistence(timeout: 5) else {
            log("no album cell")
            return nil
        }
        return cell
    }

    @MainActor
    func testEmpty() {
        logName = "empty\(suffix).txt"
        let app = launchAlbums(demo: false)
        Thread.sleep(forTimeInterval: 1.5)
        capture(app, "empty")
        app.terminate()
        log("done")
    }

    @MainActor
    func testLibraryTop() {
        logName = "library-top\(suffix).txt"
        let app = launchAlbums(demo: true)
        waitForCovers(app)
        capture(app, "library")
        app.terminate()
        log("done")
    }

    @MainActor
    func testLibrary() {
        logName = "library\(suffix).txt"
        var app = launchAlbums(demo: true)
        // The albums wait for their details for the first moments.
        capture(app, "library-waiting")
        waitForCovers(app)
        capture(app, "library")

        // iOS 27.2 keeps the search field in a drawer under the large title until the page is pulled down (HISTORY.md, Dec 17, 2026, "The search field in the pictures"). 70 pt opens the drawer, and stops short of the pull that refreshes the library.
        let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.3))
        start.press(forDuration: 0.05, thenDragTo: start.withOffset(CGVector(dx: 0, dy: 70)), withVelocity: .slow, thenHoldForDuration: 0.3)
        Thread.sleep(forTimeInterval: 1.5)
        capture(app, "library-drawer")
        let search = app.searchFields.firstMatch
        if search.waitForExistence(timeout: 3) {
            search.tap()
            Thread.sleep(forTimeInterval: 2)
            capture(app, "library-search")
            search.typeText("zzqx")
            Thread.sleep(forTimeInterval: 2)
            capture(app, "library-search-none")
            if !tapFirst(["Cancel", "close", "Close"], in: app, wait: 2) {
                // The iPad's search field has no Cancel (run 50257416426), so Albums starts again.
                app.terminate()
                app = launchAlbums(demo: true)
                waitForCovers(app)
            }
        } else {
            log("no search field after the pull")
        }

        // The page scrolled, with the title in the bar, and then back at its top.
        scrollUp(app)
        capture(app, "library-scrolled")
        scrollDown(app)
        scrollDown(app)

        // The "…" menu, with the sort order.
        if tapFirst(["More"], in: app) {
            capture(app, "library-sort-menu")
            tapOutside(app)
        }

        // The long-press menu, then the question before Delete.
        if let album = firstAlbum(app) {
            longPress(album, "the first album")
            capture(app, "menu")
            if tapLabel("Delete from Library", in: app, scroll: false) {
                capture(app, "delete-question")
                if !tapFirst(["Cancel"], in: app, wait: 2) {
                    dismissPopover(app, awayFrom: app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Delete'")).firstMatch)
                }
            } else {
                tapOutside(app)
            }
        }

        // Share, from the long-press menu.
        if let album = firstAlbum(app) {
            longPress(album, "the first album")
            if tapLabel("Share", in: app, scroll: false) {
                Thread.sleep(forTimeInterval: 1.5)
                capture(app, "share-sheet")
                if !tapFirst(["Close", "close", "Cancel"], in: app, wait: 2) { tapOutside(app) }
            } else {
                tapOutside(app)
            }
        }

        // Add Album, with the keyboard up, then its message for a link it can't read.
        if tapFirst(["Add Album"], in: app) {
            capture(app, "add")
            typeInField("hello", in: app)
            if tapFirst(["Add"], in: app) {
                capture(app, "add-problem")
            }
            tapFirst(["Cancel"], in: app)
        }
        app.terminate()
        log("done")
    }

    @MainActor
    func testTextSizes() {
        logName = "text-sizes\(suffix).txt"
        for (size, name) in Self.textSizes {
            let app = launchAlbums(demo: true, textSize: size)
            waitForCovers(app, limit: 180)
            capture(app, "library-" + name)
            app.terminate()
        }
        log("done")
    }

    /// Opens the share sheet of the page Safari shows. iOS 27.2's Safari keeps Share in its page menu (Ammy's run 49935368654).
    @MainActor
    private func openShareSheet(_ safari: XCUIApplication) -> Bool {
        if tapFirst(["Page Menu", "MoreMenuButton"], in: safari, wait: 5) && tapFirst(["Share", "ShareButton"], in: safari, wait: 5) {
            Thread.sleep(forTimeInterval: 1.5)
            return true
        }
        if tapFirst(["Share", "ShareButton"], in: safari, wait: 2) {
            Thread.sleep(forTimeInterval: 1.5)
            return true
        }
        log("no share sheet")
        return false
    }

    /// Taps an app in the share sheet's row of apps, swiping the row along to find it, and then trying the list behind More.
    @MainActor
    private func tapShareTarget(_ name: String, in app: XCUIApplication) -> Bool {
        let predicate = NSPredicate(format: "label == %@", name)
        let target = { [app.buttons.matching(predicate).firstMatch, app.cells.matching(predicate).firstMatch].first { $0.exists && $0.isHittable } }
        for _ in 0..<4 {
            if let element = target() {
                log("tapping '\(name)' in the share sheet at \(element.frame)")
                element.tap()
                return true
            }
            let inRow = NSPredicate(format: "label == 'Messages' OR label == 'Mail' OR label == 'Notes' OR label == 'Reminders' OR label == 'News' OR label == 'Safari'")
            guard let row = [app.cells.matching(inRow).firstMatch, app.buttons.matching(inRow).firstMatch].first(where: \.exists) else { break }
            log("swiping the row of apps")
            row.swipeLeft()
            Thread.sleep(forTimeInterval: 1)
        }
        if tapFirst(["More"], in: app, wait: 2) {
            capture(app, "ref-share-more")
            if let element = target() {
                log("tapping '\(name)' in the share sheet's list of apps at \(element.frame)")
                element.tap()
                return true
            }
        }
        log("no '\(name)' in the share sheet")
        capture(app, "share-no-" + name.lowercased())
        return false
    }

    /// Photographs Albums' share extension as it looks the album up and then shows what happened, which it shows for 1.4 s before it closes by itself (ShareExtension/ShareModel.swift).
    @MainActor
    private func watchShareExtension(_ app: XCUIApplication) {
        // Pictures alone at first, because a tree takes a second or more, and the extension may be in another process whose elements Safari's tree leaves out.
        for step in 0..<4 {
            shot("share-t\(step)")
            Thread.sleep(forTimeInterval: 0.3)
        }
        let states = [("Finding", "share-finding"), ("Added to", "share-result"), ("Already in", "share-result"), ("Couldn", "share-result")]
        var seen: [String] = []
        let deadline = Date().addingTimeInterval(45)
        while Date() < deadline {
            for (prefix, name) in states where !seen.contains(prefix) {
                let element = app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH %@", prefix)).firstMatch
                guard element.exists else { continue }
                seen.append(prefix)
                log("the share extension shows '\(element.label)'")
                capture(app, name)
                if name == "share-result" {
                    Thread.sleep(forTimeInterval: 3)
                    capture(app, "share-after")
                    // The extension's own Close, in its bar titled Albums. The first Close in Safari's tree is the page's banner, behind the extension (run 50257416426).
                    let close = app.navigationBars["Albums"].buttons.firstMatch
                    if close.exists && close.isHittable {
                        log("tapping the extension's '\(close.label)' at \(close.frame)")
                        close.tap()
                        Thread.sleep(forTimeInterval: 2)
                    } else {
                        log("no Close in the extension's bar")
                    }
                    return
                }
            }
            Thread.sleep(forTimeInterval: 0.2)
        }
        log("the share extension showed \(seen)")
        capture(app, "share-timeout")
    }

    @MainActor
    func testShareExtension() {
        logName = "share\(suffix).txt"
        let safari = XCUIApplication(bundleIdentifier: "com.apple.mobilesafari")
        safari.activate()
        _ = safari.wait(for: .runningForeground, timeout: 20)
        Thread.sleep(forTimeInterval: 3)
        walkWelcome(safari, "share")
        capture(safari, "ref-safari-album")
        guard openShareSheet(safari) else { return }
        capture(safari, "ref-share-sheet")
        if tapShareTarget("Albums", in: safari) {
            watchShareExtension(safari)
        }
        // Reminders' share extension, one of Apple's, for comparison. The share sheet may still be up after Albums' extension closes.
        Thread.sleep(forTimeInterval: 3)
        capture(safari, "share-closed")
        let sheetCell = safari.cells.matching(NSPredicate(format: "label == 'Reminders'")).firstMatch
        let sheetIsUp = sheetCell.exists && sheetCell.isHittable
        log("after Albums' extension the share sheet is \(sheetIsUp ? "up" : "gone")")
        if sheetIsUp || openShareSheet(safari), tapShareTarget("Reminders", in: safari) {
            Thread.sleep(forTimeInterval: 3)
            capture(safari, "ref-share-reminders")
            if !tapFirst(["Cancel", "close", "Close"], in: safari, wait: 2) { tapOutside(safari) }
        }
        safari.terminate()
        log("done")
    }

    // MARK: Apple's screens

    /// Opens one of Apple's apps. Nil when the simulator doesn't have it, because launching a missing app ends the test.
    @MainActor
    private func open(_ bundle: String, _ tag: String) -> XCUIApplication? {
        guard installed.isEmpty || installed.contains(bundle) else {
            log("\(tag): \(bundle) is not installed")
            return nil
        }
        let app = XCUIApplication(bundleIdentifier: bundle)
        app.launch()
        _ = app.wait(for: .runningForeground, timeout: 20)
        log("\(tag): opened \(bundle)")
        Thread.sleep(forTimeInterval: 3)
        answerSystemQuestion(Self.refusals, wait: 1)
        return app
    }

    /// Goes back until the page is titled `title`, because Settings opens on whatever page it showed last.
    @MainActor
    private func backTo(_ title: String, in app: XCUIApplication) {
        for _ in 0..<5 {
            let bar = app.navigationBars.firstMatch
            guard bar.exists, bar.identifier != title else { return }
            let back = bar.buttons.firstMatch
            guard back.exists else { return }
            log("back from '\(bar.identifier)'")
            back.tap()
            Thread.sleep(forTimeInterval: 1.5)
        }
    }

    /// Presses a first-run page's own button a few times over, waiting up to `wait` seconds for the first, because Photos' What's New comes a few seconds after it opens (run 50257416426).
    @MainActor
    private func walkWelcome(_ app: XCUIApplication, _ tag: String, wait: TimeInterval = 0) {
        let candidates = ["Continue", "Get Started", "Not Now", "Next", "OK", "Done"]
        for step in 1...3 {
            let deadline = Date().addingTimeInterval(step == 1 ? wait : 0)
            var found = candidates.first { app.buttons[$0].firstMatch.exists }
            while found == nil && Date() < deadline {
                Thread.sleep(forTimeInterval: 0.5)
                found = candidates.first { app.buttons[$0].firstMatch.exists }
            }
            guard let label = found else { return }
            log("\(tag) welcome \(step): '\(label)'")
            app.buttons[label].firstMatch.tap()
            Thread.sleep(forTimeInterval: 2.5)
            answerSystemQuestion(Self.refusals, wait: 1)
        }
    }

    @MainActor
    func testSettings() {
        logName = "settings\(suffix).txt"
        guard let settings = open("com.apple.Preferences", "ref-settings") else { return }
        backTo("Settings", in: settings)
        capture(settings, "ref-settings")
        settings.terminate()
        log("done")
    }

    /// Files: Recents and its "…" menu, which has a sort order as Albums' "…" menu does; Browse; and a long-press menu on one of its places.
    @MainActor
    func testFiles() {
        logName = "files\(suffix).txt"
        guard let files = open("com.apple.DocumentsApp", "ref-files") else { return }
        walkWelcome(files, "ref-files")
        if tapFirst(["Recents"], in: files) {
            capture(files, "ref-files-recents")
        }
        if tapFirst(["More"], in: files) {
            capture(files, "ref-files-more")
            tapOutside(files, CGVector(dx: 0.06, dy: 0.12))
        }
        // In run 50257416426 the keyboard came up with the menu and hid the tab bar.
        if files.keyboards.firstMatch.exists {
            log("the keyboard is up")
            tapFirst(["Cancel", "close", "Close"], in: files, wait: 2)
        }
        if tapFirst(["Browse"], in: files) {
            backTo("Browse", in: files)
            capture(files, "ref-files-browse")
            let place = files.cells.matching(NSPredicate(format: "label BEGINSWITH 'On My'")).firstMatch
            if place.waitForExistence(timeout: 3) {
                longPress(place, "a place")
                capture(files, "ref-files-press")
                tapOutside(files, CGVector(dx: 0.06, dy: 0.95))
            }
        }
        files.terminate()
        log("done")
    }

    /// Sheets that make something, as Add Album makes an album: Contacts' New Contact, Calendar's new event and Reminders' new list, for the buttons in their bars.
    @MainActor
    func testCreationSheets() {
        logName = "creation\(suffix).txt"
        if let contacts = open("com.apple.MobileAddressBook", "ref-contacts") {
            walkWelcome(contacts, "ref-contacts")
            if tapFirst(["Add"], in: contacts, wait: 5) {
                capture(contacts, "ref-contacts-new")
            }
            contacts.terminate()
        }
        if let calendar = open("com.apple.mobilecal", "ref-calendar") {
            walkWelcome(calendar, "ref-calendar")
            capture(calendar, "ref-calendar")
            if tapFirst(["Add", "Add Event", "New Event"], in: calendar, wait: 5) {
                capture(calendar, "ref-calendar-new")
            }
            calendar.terminate()
        }
        if let reminders = open("com.apple.reminders", "ref-reminders") {
            walkWelcome(reminders, "ref-reminders")
            capture(reminders, "ref-reminders")
            // After its first-run pages, Reminders may open a list instead of its page of lists (run 50257416426).
            if !reminders.buttons["Add List"].firstMatch.exists {
                tapFirst(["BackButton", "Lists", "Back"], in: reminders, wait: 2)
            }
            if tapFirst(["Add List"], in: reminders, wait: 5) {
                capture(reminders, "ref-reminders-new-list")
            }
            reminders.terminate()
        }
        log("done")
    }

    /// Photos: its grid, its Collections and their albums, and a long-press menu on a picture with the question its Delete asks.
    @MainActor
    func testPhotos() {
        logName = "photos\(suffix).txt"
        guard let photos = open("com.apple.mobileslideshow", "ref-photos") else { return }
        walkWelcome(photos, "ref-photos", wait: 10)
        capture(photos, "ref-photos")
        let picture = [photos.cells.firstMatch, photos.images.firstMatch].first { $0.exists && $0.isHittable }
        if let picture {
            longPress(picture, "a picture")
            capture(photos, "ref-photos-press")
            // The question before Delete, Apple's own beside Albums' question before Delete from Library. Cancel keeps the picture.
            if tapLabel("Delete", in: photos, scroll: false) {
                capture(photos, "ref-photos-delete-question")
                if !tapFirst(["Cancel"], in: photos, wait: 2) {
                    dismissPopover(photos, awayFrom: photos.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Delete'")).firstMatch)
                }
            } else {
                tapOutside(photos, CGVector(dx: 0.06, dy: 0.12))
            }
        }
        if tapFirst(["Collections"], in: photos, wait: 3) {
            capture(photos, "ref-photos-collections")
            if tapLabel("Albums", in: photos) {
                capture(photos, "ref-photos-albums")
            }
        }
        photos.terminate()
        log("done")
    }

    /// On an iPad, chooses Full Screen Apps in Settings' Multitasking & Gestures, so every app fills the screen without the grip that a window has in its corner. The same as the listing pictures' testFullScreenApps.
    @MainActor
    func testFullScreenApps() {
        logName = "full-screen.txt"
        let settings = XCUIApplication(bundleIdentifier: "com.apple.Preferences")
        settings.launch()
        defer {
            capture(settings, "settings-multitasking")
            settings.terminate()
        }
        let labeled = { (label: String) in settings.descendants(matching: .any).matching(NSPredicate(format: "label == %@", label)).firstMatch }
        let row = labeled("Multitasking & Gestures")
        let sidebar = [settings.collectionViews.firstMatch, settings.tables.firstMatch].first(where: \.exists) ?? settings
        var swipes = 0
        while !(row.exists && row.isHittable) && swipes < 6 {
            sidebar.swipeUp()
            swipes += 1
        }
        guard row.exists && row.isHittable else {
            XCTFail("Settings has no Multitasking & Gestures row after \(swipes) swipes")
            return
        }
        row.tap()
        let fullScreen = labeled("Full Screen Apps")
        guard fullScreen.waitForExistence(timeout: 5) else {
            XCTFail("Multitasking & Gestures has no Full Screen Apps")
            return
        }
        fullScreen.tap()
        Thread.sleep(forTimeInterval: 1)
        log("chose Full Screen Apps in Multitasking & Gestures")
    }

    // MARK: The Host app's pages

    @MainActor
    private func openHost(_ screen: String) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-labScreen", screen]
        app.launch()
        _ = app.wait(for: .runningForeground, timeout: 20)
        Thread.sleep(forTimeInterval: 2.5)
        log("opened the Host app's page '\(screen)'")
        return app
    }

    @MainActor
    func testMargins() {
        logName = "margins\(suffix).txt"
        var app = openHost("margins")
        capture(app, "lab-margins")
        let probe = app.staticTexts["probe"].firstMatch
        log("probe: \(probe.exists ? probe.label : "missing")")
        app.terminate()
        for page in ["list", "lines"] {
            app = openHost(page)
            capture(app, "lab-" + page)
            app.terminate()
        }
        log("done")
    }

    @MainActor
    func testSheetButtons() {
        logName = "sheet-buttons\(suffix).txt"
        for variant in ["albums", "close-confirm", "close-checkmark-add", "cancel-add-roles"] {
            let app = openHost("sheet-" + variant)
            capture(app, "lab-sheet-" + variant)
            typeInField("music", in: app)
            capture(app, "lab-sheet-\(variant)-typed")
            app.terminate()
        }
        log("done")
    }

    // MARK: The third run

    /// Whether the keyboard is up, and the sheet's height as its grabber reports it, for the log.
    @MainActor
    private func sheetState(_ app: XCUIApplication) -> String {
        let grabber = app.buttons["Sheet Grabber"].firstMatch
        let height = grabber.exists ? (grabber.value as? String ?? "no value") : "no grabber"
        return "keyboard \(app.keyboards.firstMatch.exists ? "up" : "down"), sheet \(height)"
    }

    /// Albums' own Add Album on a phone, opened from the bar as people open it. The first two runs reached it only on the iPad, because the share sheet before it stayed up on the iPhones. It's photographed as it opens, then 1.5 s and 4.5 s after the tap, for whether it rests at half height and whether the keyboard comes up by itself.
    @MainActor
    func testAddAlbum() {
        logName = "add-album\(suffix).txt"
        let app = launchAlbums(demo: true)
        waitForCovers(app, limit: 120)
        let add = app.buttons.matching(NSPredicate(format: "label == %@", "Add Album")).firstMatch
        if add.waitForExistence(timeout: 10) {
            log("tapping 'Add Album' at \(add.frame)")
            add.tap()
            Thread.sleep(forTimeInterval: 0.2)
            shot("add-t0")
            log("add-t0: \(sheetState(app))")
            Thread.sleep(forTimeInterval: 1.3)
            capture(app, "add")
            log("add: \(sheetState(app))")
            Thread.sleep(forTimeInterval: 3)
            capture(app, "add-later")
            log("add-later: \(sheetState(app))")
            // Since the release with the look audit's fixes, the sheet closes with the X, which VoiceOver reads as "Close".
            tapFirst(["Close", "close", "Cancel"], in: app)
        } else {
            log("no Add Album button")
        }
        app.terminate()
        log("done")
    }

    /// The card a long press opens on the first album, RAVEPOP REMIXES, which is explicit, for the E after its title (LAB uniform-lab, Dec 23, 2026).
    @MainActor
    func testCard() {
        logName = "card\(suffix).txt"
        let app = launchAlbums(demo: true)
        waitForCovers(app)
        capture(app, "card-library")
        if let album = firstAlbum(app) {
            longPress(album, "the first album")
            capture(app, "card")
        } else {
            log("no first album")
        }
        log("done")
    }

    /// The audit's fixes as the Host app draws them, before the owner's yes: Albums' grid as it is and with Music's spacing, then Add Album's sheet as it is and with SwiftUI's close and confirm buttons and no half-height detent, each sheet opened by a tap as Albums' is.
    @MainActor
    func testFixes() {
        logName = "fixes\(suffix).txt"
        for page in ["grid", "grid-fix"] {
            let app = openHost(page)
            capture(app, "lab-" + page)
            app.terminate()
        }
        for variant in ["albums", "close-confirm-full"] {
            let app = openHost("tapsheet-" + variant)
            if tapFirst(["open"], in: app) {
                capture(app, "lab-tapsheet-" + variant)
                log("\(variant): \(sheetState(app))")
                typeInField("music", in: app)
                capture(app, "lab-tapsheet-\(variant)-typed")
                log("\(variant) after typing: \(sheetState(app))")
            }
            app.terminate()
        }
        log("done")
    }
}
