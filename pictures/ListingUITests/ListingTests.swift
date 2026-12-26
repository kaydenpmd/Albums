import XCTest

/// Takes Albums' pictures for its listing: the library while it shows the albums the owner plays most.
///
/// listing-pictures.yml installs Albums as a release is built. It passes in LISTING_ALBUMS, the catalog IDs of the albums to show, most-played first, which Albums shows in a library of its own (Albums/DemoLibrary.swift), and LISTING_OUT, the folder for the pictures, each picture's accessibility tree and a log of every step. On an iPad it also passes LISTING_CLOCK, for the date in the status bar (withDemoClock).
///
/// Ammy's pictures/ListingUITests/ListingTests.swift has the same log, capture, withDemoClock and testFullScreenApps, and Nuzzle's the same log and capture. A fix to one of them goes to all three.
final class ListingTests: XCTestCase {
    private let environment = ProcessInfo.processInfo.environment
    private var outDir: URL { environment["LISTING_OUT"].map { URL(filePath: $0) } ?? .temporaryDirectory }

    private static let albums = "com.local.albums"

    override func setUp() {
        continueAfterFailure = true
    }

    /// Adds a line to log.txt, which every try and every test of the run adds to.
    private func log(_ line: String) {
        print("[listing] \(line)")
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

    /// Runs `body` while the Mac's clock, which the simulator shares, is at the date Apple stages in its pictures, 9:41 AM on Wednesday, April 1, 2026, when LISTING_CLOCK is set. An iPad's status bar shows that date. A test can't move the clock, so it makes clock-ready in LISTING_OUT, and pictures/demo_clock.sh moves the clock and makes clock-set, then puts the clock back when the test makes clock-done. The waits count on the monotonic clock, which the move doesn't change.
    @MainActor
    private func withDemoClock(_ body: () -> Void) {
        guard environment["LISTING_CLOCK"] != nil else { return body() }
        let files = FileManager.default
        let file = { (name: String) in self.outDir.appending(path: name).path }
        files.createFile(atPath: file("clock-ready"), contents: nil)
        let start = ProcessInfo.processInfo.systemUptime
        while !files.fileExists(atPath: file("clock-set")), ProcessInfo.processInfo.systemUptime - start < 30 {
            Thread.sleep(forTimeInterval: 0.2)
        }
        if files.fileExists(atPath: file("clock-set")) {
            // The status bar shows the new date within a second.
            Thread.sleep(forTimeInterval: 2)
            log("the clock is at the demo date")
        } else {
            log("the clock wasn't moved in 30 s")
        }
        body()
        files.createFile(atPath: file("clock-done"), contents: nil)
    }

    /// On an iPad, chooses Full Screen Apps in Settings' Multitasking & Gestures, so Albums fills the screen without the grip that a window has in its corner. It photographs Settings as it leaves it, and closes it whatever happened.
    @MainActor
    func testFullScreenApps() {
        let settings = XCUIApplication(bundleIdentifier: "com.apple.Preferences")
        settings.launch()
        defer {
            capture(settings, "settings")
            settings.terminate()
        }
        let labeled = { (label: String) in settings.descendants(matching: .any).matching(NSPredicate(format: "label == %@", label)).firstMatch }
        // The row is in the sidebar, which a swipe in the middle of the screen doesn't scroll.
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

    /// An album's cell, as a snapshot of the app's accessibility tree has it, by its button's identifier (AlbumGridButton in Albums/AlbumGridItem.swift): "album waiting" while the album waits for its details, "album" once it has them, and "album with cover" once its cover shows.
    private struct Cell {
        static let identifiers: Set<String> = ["album waiting", "album", "album with cover"]
        let identifier: String
        var isWaiting: Bool { identifier == "album waiting" }
        var hasCover: Bool { identifier == "album with cover" }
    }

    /// The cells at least partly on screen, from one snapshot of the app's accessibility tree. The grid also makes a few cells below the screen's edge, which this leaves out.
    @MainActor
    private func cellsOnScreen(_ app: XCUIApplication) -> [Cell] {
        guard let root = try? app.snapshot() else { return [] }
        var cells: [Cell] = []
        var unvisited = [root]
        while let element = unvisited.popLast() {
            unvisited.append(contentsOf: element.children)
            guard Cell.identifiers.contains(element.identifier), element.frame.intersects(root.frame) else { continue }
            cells.append(Cell(identifier: element.identifier))
        }
        return cells
    }

    @MainActor
    func testLibrary() {
        let ids = environment["LISTING_ALBUMS"] ?? ""
        guard !ids.isEmpty else {
            XCTFail("LISTING_ALBUMS names the albums to show")
            return
        }
        let app = XCUIApplication(bundleIdentifier: Self.albums)
        // -ShareLog NO answers the App Analytics page, so the page stays away
        // and the simulator sends no log.
        app.launchArguments = ["-demoAlbumIDs", ids, "-ShareLog", "NO"]
        app.launch()
        _ = app.wait(for: .runningForeground, timeout: 20)
        log("launched with \(ids.split(separator: ",").count) albums")

        // Albums looks up each album's details in turn, and each cell on screen then downloads its cover. Apple's iTunes Search API documentation allows about 20 requests a minute, so on a large iPad some albums on screen may still be waiting after Albums has asked about every album once. Albums asks again about the ones still waiting each time it becomes active, so while one on screen waits, the test goes to the Home Screen and back every 90 s.
        let start = Date.now
        var lastAsked = start
        var reported = ""
        while true {
            let cells = cellsOnScreen(app)
            let waiting = cells.filter(\.isWaiting).count
            let covers = cells.filter(\.hasCover).count
            let state = "\(cells.count) albums on screen, \(waiting) waiting for details, \(covers) with covers"
            if state != reported {
                log(state)
                reported = state
            }
            if !cells.isEmpty, covers == cells.count {
                break
            }
            let elapsed = Date.now.timeIntervalSince(start)
            if (cells.isEmpty && elapsed > 90) || elapsed > 480 {
                capture(app, "unfinished")
                XCTFail("Albums didn't show a cover for every album on screen in \(Int(elapsed)) s: \(state)")
                return
            }
            if waiting > 0, Date.now.timeIntervalSince(lastAsked) > 90 {
                log("to the Home Screen and back, so Albums asks again about the albums still waiting")
                XCUIDevice.shared.press(.home)
                Thread.sleep(forTimeInterval: 2)
                app.activate()
                _ = app.wait(for: .runningForeground, timeout: 20)
                lastAsked = Date.now
            }
            Thread.sleep(forTimeInterval: 2)
        }
        // A cell's identifier changes just after its cover is drawn, and 2 s more lets the screen settle.
        Thread.sleep(forTimeInterval: 2)
        withDemoClock { capture(app, "library") }
        app.terminate()
        log("done")
    }
}
