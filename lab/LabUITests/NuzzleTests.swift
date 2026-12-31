import XCTest

/// LAB (Dec 30, 2026): Nuzzle's screens upright and on both sides of an iPhone, with the app's own pretend toys and never a real one. What a turn does to a toy that runs is in nuzzle.log, whose times this Mac's clock gives too.
final class NuzzleTests: SidesCase {
    @MainActor
    private func launch(_ arguments: [String]) -> XCUIApplication {
        XCUIDevice.shared.orientation = .portrait
        let app = XCUIApplication(bundleIdentifier: "com.local.nuzzle")
        // -ShareLog NO answers the App Analytics page, so nothing is ever sent.
        app.launchArguments = arguments + ["-ShareLog", "NO"]
        app.launch()
        _ = app.wait(for: .runningForeground, timeout: 20)
        pause(2.5)
        return app
    }

    /// The App Analytics page of a new install. Nobody answers it here.
    @MainActor
    func testFirst() {
        XCUIDevice.shared.orientation = .portrait
        let app = XCUIApplication(bundleIdentifier: "com.local.nuzzle")
        app.launch()
        _ = app.buttons["Don’t Share"].firstMatch.waitForExistence(timeout: 20)
        pause(2.5)
        around(app, "page")
        if ways.count > 1 { hold(.landscapeLeft); scroll(app, by: 0.6); capture(app, "page-left-scrolled"); hold(.portrait) }
        app.terminate()
    }

    /// With no toy, and the log without entries.
    @MainActor
    func testNoToy() {
        let app = launch([])
        answerSystemQuestion(["Allow", "OK"], wait: 2)
        around(app, "no-toy"); hold(.portrait)
        if tap(["Log"], in: app) { around(app, "log-empty") }
        hold(.portrait)
        app.terminate()
    }

    /// Moves the slider with this label to a part of its width.
    @MainActor
    private func slide(_ app: XCUIApplication, _ label: String, to part: CGFloat) {
        let slider = app.sliders[label].firstMatch
        guard slider.waitForExistence(timeout: 3), slider.isHittable else { log("no slider \(label) in reach"); return }
        slider.adjust(toNormalizedSliderPosition: part); pause(0.6)
        log("\(label) is at \(slider.value ?? "?"), Stop is \(app.buttons["Stop"].firstMatch.isHittable ? "in reach" : "OUT OF REACH")")
    }

    private static let first = ["Vibration", "Vibration 1", "Rotation", "Speed"]

    @MainActor
    private func slideFirst(_ app: XCUIApplication, to part: CGFloat) {
        if let label = Self.first.first(where: { app.sliders[$0].firstMatch.exists }) { slide(app, label, to: part) } else { log("no slider: \(app.sliders.allElementsBoundByIndex.map(\.label))") }
    }

    /// The pretend Edge: as it opens, running a pattern, the end of the page, the log and the version's menu.
    @MainActor
    func testDemo() {
        let app = launch(["-demo"])
        around(app, "demo"); hold(.portrait)
        slideFirst(app, to: 0.6)
        tap(["Pulse"], in: app)
        around(app, "running")
        hold(.portrait); scroll(app, by: 0.5, times: 2)
        around(app, "running-end")
        for (tag, to) in each {
            hold(to); toTop(app)
            scroll(app, by: 0.3); capture(app, "running-scrolled-\(tag)")
            scroll(app, by: 0.5, times: 3); capture(app, "running-bottom-\(tag)"); places(app, "running-bottom-\(tag)")
            menu(of: app.staticTexts["Version"].firstMatch.exists ? app.staticTexts["Version"].firstMatch : app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH 'Version'")).firstMatch, in: app, "version-menu-\(tag)")
        }
        hold(.portrait)
        tap(["Steady"], in: app)
        let row = app.buttons["Log"].firstMatch
        if reach(row, in: app, "Log") {
            row.tap(); pause(2)
            around(app, "log")
            hold(.portrait); scroll(app, by: -0.4)
            around(app, "log-middle")
            hold(.portrait); back(app)
        }
        toTop(app)
        if ways.count > 1 { hold(.landscapeLeft) }
        if tap(["Turn Off"], in: app) { capture(app, "turned-off"); places(app, "turned-off") }
        hold(.portrait)
        app.terminate()
    }

    /// The other pretend toys, whose controls differ.
    @MainActor
    func testToys() {
        for toy in ["hush", "nora", "max", "keon", "vibsiren"] {
            let app = launch(["-demo", "-demo-toy", toy])
            around(app, "toy-\(toy)")
            for (tag, to) in each {
                hold(to); toTop(app)
                scroll(app, by: 0.5, times: 4); capture(app, "toy-\(toy)-end-\(tag)"); places(app, "toy-\(toy)-end-\(tag)")
            }
            hold(.portrait)
            app.terminate()
        }
    }

    /// Turns the phone ten times, and writes each moment down, so that nuzzle.log can be read beside them. Stop has to be in reach after every one.
    @MainActor
    private func turnAbout(_ app: XCUIApplication, _ what: String) {
        log("TURNS BEGIN \(what)")
        for to: UIDeviceOrientation in [.landscapeLeft, .portrait, .landscapeRight, .portrait, .landscapeLeft, .landscapeRight, .landscapeLeft, .portrait, .landscapeRight, .portrait] {
            log("TURN \(what) to \(to.rawValue)")
            XCUIDevice.shared.orientation = to
            pause(1.6)
            let stop = app.buttons["Stop"].firstMatch
            log("Stop is \(stop.exists && stop.isHittable ? "in reach at \(stop.frame)" : "OUT OF REACH") in \(app.windows.firstMatch.frame)")
        }
        log("TURNS END \(what)")
    }

    private static let tenTurns: [UIDeviceOrientation] = [.landscapeLeft, .portrait, .landscapeRight, .portrait, .landscapeLeft, .landscapeRight, .landscapeLeft, .portrait, .landscapeRight, .portrait]

    /// Stop after `way`, and then a finger on the place where the thumb was before it. The lab build's log says where iOS draws the thumb and what each touch sends.
    @MainActor
    private func stale(_ name: String, _ touch: String, _ arguments: [String] = [], way: (XCUIApplication) -> Void) {
        let app = launch(["-demo"] + arguments)
        guard let label = Self.first.first(where: { app.sliders[$0].firstMatch.exists }) else { log("no slider"); return }
        let slider = app.sliders[label].firstMatch
        slideFirst(app, to: 0.6); pause(1)
        way(app)
        log("STALE \(name) \(touch): Stop is next")
        app.buttons["Stop"].firstMatch.tap(); pause(1.6)
        if touch == "tap" { capture(app, "stale-\(name)") }
        log("STALE \(name) \(touch): the finger is next, \(label) is at \(slider.value ?? "?") in \(slider.frame), Stop at \(app.buttons["Stop"].firstMatch.frame)")
        let at = slider.coordinate(withNormalizedOffset: CGVector(dx: 0.59, dy: 0.5))
        switch touch {
        case "tap": at.tap()
        case "hold": at.press(forDuration: 1.2)
        default: at.press(forDuration: 0.3, thenDragTo: at.withOffset(CGVector(dx: 16, dy: 0)), withVelocity: .slow, thenHoldForDuration: 0.5)
        }
        log("STALE \(name) \(touch): the finger is up, \(label) is at \(slider.value ?? "?")"); pause(1.2)
        if touch == "drag" { shot("touched-\(name)") }
        log("STALE \(name) \(touch): END, \(label) is at \(slider.value ?? "?")")
        hold(.portrait)
        app.terminate()
    }

    /// What a person may do upright between a level and Stop, in the release.
    @MainActor
    func testStaleUpright() {
        for touch in ["tap", "hold", "drag"] {
            stale("still", touch) { _ in }
            stale("speed", touch, ["-demo-toy", "keon"]) { _ in }
            stale("twice", touch) { app in app.buttons["Stop"].firstMatch.tap(); pause(1); slideFirst(app, to: 0.6); pause(1) }
            stale("flick", touch) { app in
                let slider = app.sliders[Self.first.first { app.sliders[$0].firstMatch.exists } ?? ""].firstMatch
                let from = slider.coordinate(withNormalizedOffset: CGVector(dx: 0.59, dy: 0.5))
                from.press(forDuration: 0.05, thenDragTo: slider.coordinate(withNormalizedOffset: CGVector(dx: 0.3, dy: 0.5)), withVelocity: .fast, thenHoldForDuration: 0); pause(1)
                slider.coordinate(withNormalizedOffset: CGVector(dx: 0.3, dy: 0.5)).press(forDuration: 0.05, thenDragTo: from, withVelocity: .fast, thenHoldForDuration: 0); pause(1)
            }
            stale("scrolled", touch) { app in scroll(app, by: 0.5, times: 3); toTop(app) }
            stale("pattern", touch) { app in tap(["Pulse"], in: app); pause(4) }
            stale("log", touch) { app in
                let row = app.buttons["Log"].firstMatch
                if reach(row, in: app, "Log") { row.tap(); pause(2); back(app) }
                toTop(app)
            }
            stale("home", touch) { app in XCUIDevice.shared.press(.home); pause(2.5); app.activate(); pause(2) }
            stale("theme", touch) { _ in XCUIDevice.shared.appearance = .light; pause(1.5); XCUIDevice.shared.appearance = .dark; pause(1.5) }
            stale("turned", touch) { _ in for to in Self.tenTurns { XCUIDevice.shared.orientation = to; pause(1) } }
        }
    }

    /// Stop after turns, with each of the lab build's ways to keep the thumb at its level.
    @MainActor
    func testStale() {
        let ways: [String: [UIDeviceOrientation]] = ["left": [.landscapeLeft], "back": [.landscapeLeft, .portrait], "five": Array(Self.tenTurns.prefix(5)), "ten": Self.tenTurns]
        func go(_ fix: String, _ name: String, _ touch: String, _ arguments: [String] = []) {
            stale("\(fix)-\(name)", touch, ["-labFix", fix] + arguments) { app in
                for to in ways[name.replacingOccurrences(of: "speed", with: "ten")] ?? [] { XCUIDevice.shared.orientation = to; pause(1.6) }
                if let label = Self.first.first(where: { app.sliders[$0].firstMatch.exists }) { reachSlider(app.sliders[label].firstMatch, in: app) }
            }
        }
        for touch in ["tap", "hold", "drag"] {
            for name in ["ten", "five", "back", "left"] { go("none", name, touch) }
            go("none", "speed", touch, ["-demo-toy", "keon"])
        }
        for touch in ["tap", "drag"] {
            for fix in ["id", "redraw", "fresh", "animate"] { for name in ["ten", "left"] { go(fix, name, touch) } }
        }
    }

    /// A steady level, a pattern and strokes, each through ten turns, and then Stop with the phone on its side.
    @MainActor
    func testRunning() {
        var app = launch(["-demo"])
        slideFirst(app, to: 0.6); pause(1.5)
        turnAbout(app, "a steady level")
        pause(1.5)
        tap(["Pulse"], in: app); log("RUNS Pulse"); pause(5)
        turnAbout(app, "Pulse")
        pause(3)
        hold(.landscapeLeft)
        capture(app, "stop-before")
        log("STOP is next"); app.buttons["Stop"].firstMatch.tap(); log("STOP was pressed"); pause(2)
        capture(app, "stop-after"); places(app, "stop-after")
        turnAbout(app, "after Stop")
        hold(.portrait)
        app.terminate()
        app = launch(["-demo", "-demo-toy", "keon"])
        slideFirst(app, to: 0.5); log("RUNS strokes"); pause(4)
        turnAbout(app, "strokes")
        hold(.landscapeRight)
        log("STOP is next"); app.buttons["Stop"].firstMatch.tap(); log("STOP was pressed"); pause(2)
        capture(app, "strokes-stopped")
        hold(.portrait)
        app.terminate()
    }

    /// Scrolls until the whole slider is between the top of the screen and the buttons.
    @MainActor
    private func reachSlider(_ slider: XCUIElement, in app: XCUIApplication) {
        for _ in 0..<10 {
            let bar = ["Stop", "Turn Off"].map { app.buttons[$0].firstMatch }.filter(\.exists).map(\.frame.minY).min() ?? .infinity
            if slider.exists, slider.frame.minY > 40, slider.frame.maxY < bar - 6 { log("HELD the slider is clear at \(slider.frame)"); return }
            scroll(app, by: slider.exists && slider.frame.minY <= 40 ? -0.1 : 0.1)
        }
        log("HELD the slider isn't clear of the buttons")
    }

    /// A finger that holds the slider while the phone turns: from upright to each side, from a side to upright, and from one side to the other. In the last two cases the finger rests on the thumb and moves only after the turn. The level may not change, and a new touch has to move the slider again.
    @MainActor
    func testHeldTurn() {
        for (name, start, to) in [("left", UIDeviceOrientation.portrait, UIDeviceOrientation.landscapeLeft), ("right", .portrait, .landscapeRight), ("upright", .landscapeLeft, .portrait), ("across", .landscapeLeft, .landscapeRight), ("resting", .portrait, .landscapeLeft), ("resting-turned", .landscapeLeft, .portrait)] {
            let app = launch(["-demo"])
            let resting = name.hasPrefix("resting")
            hold(start)
            guard let label = Self.first.first(where: { app.sliders[$0].firstMatch.exists }) else { log("no slider"); return }
            let slider = app.sliders[label].firstMatch
            reachSlider(slider, in: app)
            let from = slider.coordinate(withNormalizedOffset: CGVector(dx: 0.03, dy: 0.5)), there = slider.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
            if resting { slideFirst(app, to: 0.5) }
            let device: NSObject = XCUIDevice.shared
            let turning = Timer(timeInterval: 3, repeats: false) { [self] _ in
                log("HELD TURN to \(name)"); device.setValue(to.rawValue, forKey: "orientation"); log("HELD TURN done")
            }
            RunLoop.main.add(turning, forMode: .common)
            log("HELD the finger goes down")
            if resting {
                there.press(forDuration: 6, thenDragTo: there.withOffset(CGVector(dx: 6, dy: 0)), withVelocity: .slow, thenHoldForDuration: 1)
            } else {
                from.press(forDuration: 0.1, thenDragTo: there, withVelocity: .default, thenHoldForDuration: 7)
            }
            log("HELD the finger is up, \(label) is at \(slider.exists ? "\(slider.value ?? "?")" : "gone")")
            turning.invalidate()
            pause(1.5)
            capture(app, "held-\(name)"); places(app, "held-\(name)")
            hold(.portrait); toTop(app)
            slideFirst(app, to: 0.8); log("HELD after a new touch \(label) is at \(slider.exists ? "\(slider.value ?? "?")" : "gone")")
            app.terminate()
        }
    }

    /// The largest text size, where Stop and Turn Off are one above the other.
    @MainActor
    func testLarge() {
        let app = launch(["-demo"])
        around(app, "large")
        for (tag, to) in each {
            hold(to); toTop(app)
            scroll(app, by: 0.4, times: 2); capture(app, "large-scrolled-\(tag)")
            scroll(app, by: 0.5, times: 8); capture(app, "large-end-\(tag)"); places(app, "large-end-\(tag)")
        }
        hold(.portrait)
        app.terminate()
    }
}
