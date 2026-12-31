import UIKit
import XCTest

/// LAB (albums-lab, from guidelines-lab-albums of Dec 26, 2026): never merged. What the tests here share: pictures with their accessibility trees, a log, and taps that say what they found. The helpers come from the look audit's lab in Albums (branch look-audit, Dec 22, 2026).
class LabCase: XCTestCase {
    let environment = ProcessInfo.processInfo.environment
    var out: URL { environment["LAB_OUT"].map { URL(filePath: $0) } ?? .temporaryDirectory }
    var suffix: String { environment["LAB_SUFFIX"] ?? "" }
    let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
    static let refusals = ["Don’t Allow", "Don't Allow", "Not Now", "Ask App Not to Track", "Cancel", "OK"]

    override func setUp() { continueAfterFailure = true }

    /// How LAB_SIDE says to hold the device.
    var side: UIDeviceOrientation { Self.sides[environment["LAB_SIDE"] ?? ""] ?? .portrait }
    static let sides: [String: UIDeviceOrientation] = ["portrait": .portrait, "left": .landscapeLeft, "right": .landscapeRight]

    @MainActor
    func turn(_ to: UIDeviceOrientation) {
        XCUIDevice.shared.orientation = to
        pause(2.5)
    }

    func write(_ line: String, to name: String) {
        let url = out.appending(path: name)
        if let handle = try? FileHandle(forWritingTo: url) {
            _ = try? handle.seekToEnd()
            try? handle.write(contentsOf: Data((line + "\n").utf8))
            try? handle.close()
        } else {
            try? (line + "\n").write(to: url, atomically: true, encoding: .utf8)
        }
    }

    func log(_ line: String) {
        print("[lab] \(line)")
        write(Date.now.formatted(Date.ISO8601FormatStyle(includingFractionalSeconds: true)) + " \(suffix): " + line, to: "log.txt")
    }

    @MainActor
    func shot(_ name: String) {
        try? XCUIScreen.main.screenshot().pngRepresentation.write(to: out.appending(path: name + suffix + ".png"))
        log("shot \(name)")
    }

    /// A picture of the screen and the app's accessibility tree, under one name.
    @MainActor
    func capture(_ app: XCUIApplication, _ name: String) {
        shot(name)
        try? app.debugDescription.write(to: out.appending(path: name + suffix + "__tree.txt"), atomically: true, encoding: .utf8)
    }

    func pause(_ seconds: TimeInterval) { Thread.sleep(forTimeInterval: seconds) }

    @MainActor
    func open(_ bundle: String) -> XCUIApplication {
        let app = XCUIApplication(bundleIdentifier: bundle)
        app.launch()
        _ = app.wait(for: .runningForeground, timeout: 20)
        log("opened \(bundle)")
        pause(3)
        answerSystemQuestion(Self.refusals, wait: 1)
        return app
    }

    @MainActor
    @discardableResult
    func answerSystemQuestion(_ answers: [String], wait: TimeInterval) -> Bool {
        let alert = springboard.alerts.firstMatch
        guard alert.waitForExistence(timeout: wait) else { return false }
        log("system question '\(alert.label)'")
        for answer in answers {
            let button = alert.buttons[answer].firstMatch
            guard button.exists else { continue }
            button.tap()
            log("answered '\(answer)'")
            pause(1.5)
            return true
        }
        return false
    }

    /// Presses a first-run page's own button a few times over, waiting up to `wait` seconds for the first.
    @MainActor
    func walkWelcome(_ app: XCUIApplication, wait: TimeInterval = 0) {
        let candidates = ["Continue", "Get Started", "Not Now", "Next", "OK", "Done"]
        for step in 1...3 {
            let deadline = Date().addingTimeInterval(step == 1 ? wait : 0)
            var found = candidates.first { app.buttons[$0].firstMatch.exists }
            while found == nil && Date() < deadline {
                pause(0.5)
                found = candidates.first { app.buttons[$0].firstMatch.exists }
            }
            guard let label = found else { return }
            log("welcome \(step): '\(label)'")
            app.buttons[label].firstMatch.tap()
            pause(2.5)
            answerSystemQuestion(Self.refusals, wait: 1)
        }
    }

    /// Every element of the app at one moment. It takes about a second, where asking each element of a page by itself took half a minute on the iPad.
    @MainActor
    func elements(_ app: XCUIApplication) -> [any XCUIElementSnapshot] {
        guard let root = try? app.snapshot() else { return [] }
        var all: [any XCUIElementSnapshot] = []
        func walk(_ element: any XCUIElementSnapshot) {
            all.append(element)
            element.children.forEach(walk)
        }
        walk(root)
        return all
    }

    /// The albums that can be tapped, the first `most` of them.
    @MainActor
    func covers(_ app: XCUIApplication, _ most: Int = .max) -> [XCUIElement] {
        var found: [XCUIElement] = []
        for album in app.buttons.matching(identifier: "album with cover").allElementsBoundByIndex where found.count < most && album.exists && album.isHittable { found.append(album) }
        return found
    }

    /// The first element on screen whose label is one of `labels` or starts with one of `prefixes`, among buttons, cells, texts and anything else, in that order.
    @MainActor
    func find(_ labels: [String], prefixes: [String] = [], in app: XCUIApplication, wait: TimeInterval = 3) -> XCUIElement? {
        let deadline = Date().addingTimeInterval(wait)
        repeat {
            for (format, names) in [("label == %@ OR identifier == %@", labels), ("label BEGINSWITH %@ OR identifier BEGINSWITH %@", prefixes)] {
                for name in names {
                    let predicate = NSPredicate(format: format, name, name)
                    for query in [app.buttons, app.cells, app.staticTexts, app.otherElements] {
                        let match = query.matching(predicate).firstMatch
                        if match.exists && match.isHittable { return match }
                    }
                }
            }
            pause(0.4)
        } while Date() < deadline
        return nil
    }

    @MainActor
    @discardableResult
    func tap(_ labels: [String], prefixes: [String] = [], in app: XCUIApplication, wait: TimeInterval = 3, rest: TimeInterval = 2) -> Bool {
        guard let element = find(labels, prefixes: prefixes, in: app, wait: wait) else {
            log("nothing to tap for \(labels + prefixes)")
            return false
        }
        log("tapping '\(element.label)' at \(element.frame)")
        element.tap()
        pause(rest)
        return true
    }

    @MainActor
    func tapAt(_ app: XCUIApplication, _ x: CGFloat, _ y: CGFloat) {
        log("tapping at \(x), \(y)")
        // The window's, because an iPad's app counts from its window's corner and the screen doesn't.
        let window = app.windows.firstMatch
        (window.exists ? window : app).coordinate(withNormalizedOffset: CGVector(dx: x, dy: y)).tap()
        pause(1.5)
    }

    /// Where across the window `scroll` puts its finger.
    func grip(in window: CGRect) -> CGFloat { 0.5 }

    /// Drags the page by a part of its window's height, up when `part` is over 0. On a Pro Max on its side `swipeUp` moved nothing.
    @MainActor
    func scroll(_ app: XCUIApplication, by part: CGFloat, times: Int = 1) {
        let window = app.windows.firstMatch, across = grip(in: window.frame)
        for _ in 0..<times {
            window.coordinate(withNormalizedOffset: CGVector(dx: across, dy: 0.55 + part / 2))
                .press(forDuration: 0.03, thenDragTo: window.coordinate(withNormalizedOffset: CGVector(dx: across, dy: 0.55 - part / 2)), withVelocity: .default, thenHoldForDuration: 0.1)
            pause(0.5)
        }
        pause(1)
    }

    /// Says to the script outside that it can go on, by leaving ready-NAME, and waits until it leaves done-NAME.
    @MainActor
    func handOver(_ name: String, wait: TimeInterval = 150) {
        write("ready", to: "ready-\(name)")
        let deadline = Date().addingTimeInterval(wait), done = out.appending(path: "done-\(name)").path(percentEncoded: false)
        while !FileManager.default.fileExists(atPath: done) && Date() < deadline { pause(0.5) }
        log("\(name) is over")
    }

    /// Closes a question that iOS draws beside what it's about, which has no Cancel, with a tap on the larger part of the page that it leaves free.
    @MainActor
    func dismissQuestion(_ app: XCUIApplication) {
        let window = app.windows.firstMatch.frame, bubble = app.popovers.firstMatch
        let frame = bubble.exists ? bubble.frame : .zero
        let above = frame.minY - window.minY, below = window.maxY - frame.maxY
        log("the question is at \(frame) in \(window)")
        tapAt(app, 0.5, (below > above ? window.height - below / 3 : above / 2) / window.height)
        log("dismiss region \(app.otherElements["PopoverDismissRegion"].exists ? "still there" : "gone")")
    }

    /// Drags the grip in the corner of an iPad's window to a place on the screen.
    @MainActor
    func resize(_ app: XCUIApplication, to x: CGFloat, _ y: CGFloat = 0.9) {
        let frame = app.windows.firstMatch.frame
        springboard.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: frame.maxX - 6, dy: frame.maxY - 6))
            .press(forDuration: 0.3, thenDragTo: springboard.coordinate(withNormalizedOffset: CGVector(dx: x, dy: y)), withVelocity: .slow, thenHoldForDuration: 0.5)
        pause(2.5)
        log("dragged the corner to \(x), \(y): the window was \(frame) and is \(app.windows.firstMatch.frame), the app is \(app.frame)")
    }
}
