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
        if ways.count > 1 {
            hold(.landscapeLeft); scroll(app, by: 0.6); capture(app, "page-left-scrolled")
            // From the text itself. Before iOS 26 the drag above starts on the buttons' bar, which doesn't scroll the page.
            for (tag, to) in [("left", UIDeviceOrientation.landscapeLeft), ("right", .landscapeRight)] {
                hold(to)
                let window = app.windows.firstMatch
                window.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.45)).press(forDuration: 0.05, thenDragTo: window.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.05)), withVelocity: .default, thenHoldForDuration: 0.2); pause(1.2)
                capture(app, "page-\(tag)-text-dragged"); places(app, "page-\(tag)-text-dragged")
            }
            hold(.portrait)
        }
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
                scroll(app, by: 0.5, times: 7); capture(app, "toy-\(toy)-end-\(tag)"); places(app, "toy-\(toy)-end-\(tag)")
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

    /// Where the thumb of the first slider is, from the left end of the slider, by the last line about it in the lab build's own log. The simulator keeps an app's files on the Mac's disk, and a test there can read them.
    private func thumbAt() -> CGFloat? {
        let apps = URL.documentsDirectory.deletingLastPathComponent().deletingLastPathComponent()
        for app in (try? FileManager.default.contentsOfDirectory(at: apps, includingPropertiesForKeys: nil)) ?? [] {
            guard let text = try? String(contentsOf: app.appending(path: "Documents/nuzzle.log"), encoding: .utf8) else { continue }
            guard let line = text.split(separator: "\n").last(where: { $0.contains("[lab] slider ") || $0.contains("[lab] no slider") }) else { return nil }
            return line.components(separatedBy: " thumb ").dropFirst().first.flatMap { Double($0.prefix { $0.isNumber || $0 == "-" }) }.map { CGFloat($0) }
        }
        log("LIFT the app's log can't be read")
        return nil
    }

    /// One finger that lifts, then Stop, Turn Off or a toy that goes away and comes back, and then a finger at the thumb's old place and one on the thumb itself.
    @MainActor
    private func lifted(_ way: String, _ lift: String, _ number: Int) {
        let name = "\(way)-\(lift)-\(number)"
        let lab = ["gone": ["-labLose", "off"], "lost": ["-labLose", "6"], "stopped": ["-labStop", "3"]]
        let app = launch(["-demo"] + (lab[way] ?? []))
        let slider = app.sliders["Vibration"].firstMatch
        guard slider.waitForExistence(timeout: 10) else { log("LIFT \(name): NO SLIDER"); return }
        let wide = slider.frame.width, half = slider.frame.height / 2
        func at(_ x: CGFloat) -> XCUICoordinate { slider.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: x, dy: half)) }
        func value() -> String { slider.exists ? "\(slider.value ?? "?")" : "gone" }
        let goal = 18 + 0.6 * (wide - 36)
        log("LIFT \(name): START, wide \(Int(wide))")
        let first = at(thumbAt() ?? 18)
        switch lift {
        case "flick": first.press(forDuration: 0.05, thenDragTo: at(goal), withVelocity: .fast, thenHoldForDuration: 0)
        case "slide": first.press(forDuration: 0.05, thenDragTo: at(goal), withVelocity: .default, thenHoldForDuration: 0.1)
        case "crawl": first.press(forDuration: 0.05, thenDragTo: at(goal), withVelocity: XCUIGestureVelocity(14), thenHoldForDuration: 0.3)
        default: first.press(forDuration: 0.05, thenDragTo: at(goal), withVelocity: .default, thenHoldForDuration: 12)
        }
        log("LIFT \(name): UP, Vibration is at \(value())"); pause(1.6)
        let stays = lift == "held" || lift == "crawl"
        let old = stays ? goal : thumbAt() ?? goal
        switch way {
        case "stop": app.buttons["Stop"].firstMatch.tap()
        case "off", "gone": app.buttons["Turn Off"].firstMatch.tap()
        default: break
        }
        if way == "gone" { pause(5) } else if way == "lost", !stays { pause(8) }
        _ = slider.waitForExistence(timeout: 10); pause(1.6)
        log("LIFT \(name): AFTER, Vibration is at \(value()), its thumb at \(Int(thumbAt() ?? -1)), before at \(Int(old))")
        if number == 1 { capture(app, "lift-\(way)-\(lift)") }
        at(old).press(forDuration: 0.3, thenDragTo: at(old + 16), withVelocity: .slow, thenHoldForDuration: 0.4)
        log("LIFT \(name): OLD PLACE dragged, Vibration is at \(value())"); pause(1.6)
        if number == 1 { shot("lift-\(way)-\(lift)-touched") }
        let thumb = thumbAt() ?? 18
        at(thumb).press(forDuration: 0.2, thenDragTo: at(thumb + 60), withVelocity: XCUIGestureVelocity(90), thenHoldForDuration: 0.3)
        log("LIFT \(name): THUMB dragged from \(Int(thumb)), Vibration is at \(value())"); pause(1.6)
        log("LIFT \(name): END, its thumb at \(Int(thumbAt() ?? -1))")
        app.terminate()
    }

    /// What Stop, Turn Off and a lost toy do to the thumb after a finger has lifted, and what the next finger sends.
    @MainActor
    func testLift() {
        for (way, lift, times) in [("stop", "flick", 4), ("stop", "slide", 4), ("off", "flick", 3), ("off", "slide", 2), ("gone", "flick", 2), ("lost", "flick", 2), ("lost", "held", 2)] {
            for number in 1...times { lifted(way, lift, number) }
        }
    }

    /// A finger that stays down, still or moving on, while the toy goes and comes back, and while its levels go to 0, as Stop pressed with another finger does.
    @MainActor
    func testHeld() {
        lifted("lost", "held", 1); lifted("stopped", "held", 1)
        for number in 1...2 { lifted("lost", "crawl", number) }
        for number in 1...3 { lifted("stopped", "crawl", number) }
    }

    /// Drags as the app and iOS see them, frame by frame: along the whole slider and back, slowly, at iOS's usual speed and fast, some with the finger still moving as it lifts. Then a stroker's Bottom, which can't pass Top.
    @MainActor
    func testDrags() {
        var app = launch(["-demo", "-labFrames", "YES"])
        func drag(_ label: String, _ name: String, from: CGFloat, to part: CGFloat, _ speed: XCUIGestureVelocity, rest: TimeInterval) {
            let slider = app.sliders[label].firstMatch
            guard slider.waitForExistence(timeout: 10) else { log("DRAG \(name): NO SLIDER"); return }
            let wide = slider.frame.width, half = slider.frame.height / 2
            func at(_ x: CGFloat) -> XCUICoordinate { slider.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: x, dy: half)) }
            log("DRAG \(name): START, \(label) from \(Int(from)) to \(Int(18 + part * (wide - 36))), wide \(Int(wide))")
            at(from).press(forDuration: 0.2, thenDragTo: at(18 + part * (wide - 36)), withVelocity: speed, thenHoldForDuration: rest)
            log("DRAG \(name): UP, \(label) is at \(slider.value ?? "?")"); pause(1.6)
            log("DRAG \(name): END")
        }
        for (name, part, speed, rest) in [("slow", 1, XCUIGestureVelocity(90), 0.5), ("slow-back", 0.4, XCUIGestureVelocity(90), 0), ("usual", 0.8, .default, 0.3), ("usual-back", 0.3, .default, 0), ("fast", 0.9, .fast, 0), ("fast-back", 0.1, .fast, 0)] as [(String, CGFloat, XCUIGestureVelocity, TimeInterval)] {
            drag("Vibration", name, from: thumbAt() ?? 18, to: part, speed, rest: rest)
        }
        capture(app, "dragged")
        app.terminate()
        app = launch(["-demo", "-demo-toy", "keon", "-labFrames", "YES"])
        for (label, name, part) in [("Top", "top", 0.5), ("Bottom", "bottom-past-top", 0.9)] as [(String, String, CGFloat)] {
            let slider = app.sliders[label].firstMatch
            guard slider.waitForExistence(timeout: 10) else { log("DRAG \(name): NO SLIDER"); continue }
            let percent = Double("\(slider.value ?? "0")".prefix { $0.isNumber }) ?? 0
            drag(label, name, from: 18 + percent / 100 * (slider.frame.width - 36), to: part, .default, rest: 0.3)
        }
        capture(app, "dragged-stroker")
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

    /// The page at its top, where an SE's side has Vibration right over the buttons. A finger on the thumb has to move it there without a scroll. The bar has iOS's own 16 pt over its buttons first, and then less.
    @MainActor
    func testTopOfPage() {
        for top in ["own", "16"] {
            let app = launch(["-demo"] + (top == "own" ? [] : ["-labBarTop", top]))
            for (tag, to) in each {
                hold(to); toTop(app)
                let slider = app.sliders["Vibration"].firstMatch, stop = app.buttons["Stop"].firstMatch
                guard slider.waitForExistence(timeout: 10) else { log("TOP \(top) \(tag): no slider"); continue }
                for part in [0.25, 0.5, 0.75] {
                    stop.tap(); pause(1.2)
                    let before = "\(slider.value ?? "?")"
                    let from = slider.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: thumbAt() ?? 18, dy: slider.frame.height * part))
                    from.press(forDuration: 0.1, thenDragTo: from.withOffset(CGVector(dx: 90, dy: 0)), withVelocity: .slow, thenHoldForDuration: 0.2); pause(1)
                    log("TOP \(top) \(tag): the slider is at \(slider.frame.minY) to \(slider.frame.maxY), Stop starts at \(stop.frame.minY), and a drag at \(part) of its height took it from \(before) to \(slider.value ?? "?")")
                }
                capture(app, "top-\(top)-\(tag)")
                scroll(app, by: 0.5, times: 4); capture(app, "foot-\(top)-\(tag)"); places(app, "foot-\(top)-\(tag)")
            }
            hold(.portrait); app.terminate()
        }
    }

    /// How far the last finger moved the page, by the lab build's own log, which says where the page is as a finger goes down and as it lifts.
    private func pageMoved() -> String {
        let apps = URL.documentsDirectory.deletingLastPathComponent().deletingLastPathComponent()
        for app in (try? FileManager.default.contentsOfDirectory(at: apps, includingPropertiesForKeys: nil)) ?? [] {
            guard let text = try? String(contentsOf: app.appending(path: "Documents/nuzzle.log"), encoding: .utf8) else { continue }
            func last(_ what: String) -> Int? { text.split(separator: "\n").last { $0.contains("[lab] page \(what) at ") }?.components(separatedBy: " at ").dropFirst().first.flatMap { Int($0.prefix { $0.isNumber || $0 == "-" }) } }
            guard let down = last("down"), let up = last("up") else { return "nowhere, by the log" }
            return "\(up - down) from \(down)"
        }
        return "nowhere, because the log can't be read"
    }

    /// Whether the page scrolls on a side, by how the phone was held when the app started and by where the finger goes down: near the edge, in the middle, and beside the buttons.
    @MainActor
    func testScrollOnSide() {
        for (began, start) in [("upright", UIDeviceOrientation.portrait), ("sideways", .landscapeRight)] {
            for (tag, to) in [("left", UIDeviceOrientation.landscapeLeft), ("right", .landscapeRight)] {
                hold(start)
                let app = launch(["-demo"])
                hold(to); pause(1)
                let window = app.windows.firstMatch, size = window.frame.size
                let beside = app.buttons["Stop"].firstMatch.frame.midY
                func at(_ x: CGFloat, _ y: CGFloat) -> XCUICoordinate { window.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: x, dy: y)) }
                for (place, x, y) in [("near the edge", 20, size.height * 0.6), ("in the middle", size.width / 2, 150), ("left of Stop", 90, beside), ("right of Turn Off", size.width - 90, beside), ("near the edge again", 20, size.height * 0.6)] as [(String, CGFloat, CGFloat)] {
                    at(x, y).press(forDuration: 0.05, thenDragTo: at(x, y - 100), withVelocity: .default, thenHoldForDuration: 0.2); pause(2)
                    log("SCROLL began \(began), \(tag), \(place) at \(Int(x)) \(Int(y)): the page moved by \(pageMoved())")
                    at(size.width / 2, 90).press(forDuration: 0.05, thenDragTo: at(size.width / 2, 260), withVelocity: .default, thenHoldForDuration: 0.1); pause(1)
                }
                app.terminate()
            }
        }
        hold(.portrait)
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

    /// The first row in each state without a toy, which only the lab's build can show in a simulator (`-labLink`).
    @MainActor
    func testLooking() {
        for state in ["searching", "connecting", "bluetoothOff", "notAllowed"] {
            let app = launch(["-labLink", state])
            for (tag, to) in each { hold(to); capture(app, "row-\(state)-\(tag)") }
            hold(.portrait)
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
            for part in 1...4 { scroll(app, by: 0.5, times: 3); capture(app, "large-part\(part)-\(tag)") }
            scroll(app, by: 0.5, times: 3); capture(app, "large-end-\(tag)"); places(app, "large-end-\(tag)")
        }
        hold(.portrait)
        app.terminate()
    }
}
