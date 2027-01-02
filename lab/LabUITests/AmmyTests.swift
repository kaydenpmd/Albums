import XCTest

/// LAB (Dec 30, 2026): Ammy's screens upright and on both sides of an iPhone.
final class AmmyTests: SidesCase {
    private var endpoint: String { "https://\(environment["LAB_HOST"] ?? "127.0.0.1")/now-playing" }
    private var song: [String] { environment["LAB_SONG"].map { ["-demoStoreID", $0] } ?? [] }

    @MainActor
    private func launch(_ arguments: [String]) -> XCUIApplication {
        XCUIDevice.shared.orientation = .portrait
        let app = XCUIApplication(bundleIdentifier: "com.local.ammy")
        // -ShareLog NO answers the App Analytics page, so nothing is ever sent.
        app.launchArguments = arguments + ["-ShareLog", "NO"]
        app.launch()
        _ = app.wait(for: .runningForeground, timeout: 20)
        return app
    }

    /// Ammy sending the demo's song to the receiver on this Mac.
    @MainActor
    private func sending(_ extra: [String] = []) -> XCUIApplication {
        let app = launch(["-relay_endpoint", endpoint] + song + extra)
        let connected = app.descendants(matching: .any).matching(NSPredicate(format: "label ENDSWITH ', Connected' OR (label == 'Status' AND value == 'Connected')")).firstMatch
        // A new simulator's first connection can take longer than Ammy waits for one.
        for attempt in 1...4 {
            let deadline = Date().addingTimeInterval(45)
            while !connected.exists && Date() < deadline { answerSystemQuestion(["Allow", "OK"], wait: 0.5) }
            if connected.exists { break }
            log("not connected in try \(attempt)")
            app.terminate(); pause(2); app.launch()
        }
        // The section's title says Now Playing since Dec 30, 2026, so the card is found by its artist.
        let playing = app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS 'Cardi B'")).firstMatch.waitForExistence(timeout: 20)
        log("Ammy is \(connected.exists ? "connected" : "not connected") and \(playing ? "shows the song" : "shows no song")")
        pause(2.5)
        return app
    }

    /// Drags the page until the field is clear of the buttons over the foot of the screen, which would take the tap.
    @MainActor
    private func reachField(_ field: XCUIElement, in app: XCUIApplication, _ name: String) -> Bool {
        let window = app.windows.firstMatch, size = window.frame.size
        // On a side with the keyboard up, a flick of 50 pt moves the page by up to 300, past the field and back again. So the drags there end with a stop, and move the page by as much as the field needs.
        for _ in 0..<9 where size.width > size.height && keyboardTop(app) < size.height && field.exists {
            let limit = keyboardTop(app), move = field.frame.midY - (20 + limit) / 2
            if field.frame.minY > 20, field.frame.maxY < limit - 6 { break }
            func at(_ y: CGFloat) -> XCUICoordinate { window.coordinate(withNormalizedOffset: CGVector(dx: grip(in: window.frame), dy: y / size.height)) }
            let from = move > 0 ? limit - 14 : 35, to = min(max(from - move, 24), limit - 10)
            at(from).press(forDuration: 0.05, thenDragTo: at(to), withVelocity: .slow, thenHoldForDuration: 0.3); pause(0.8)
            log("\(name): dragged from \(Int(from)) to \(Int(to)), it's at \(field.exists ? "\(Int(field.frame.minY))" : "nowhere")")
        }
        for _ in 0..<9 {
            let bar = min(["Stop", "Start", "Restart"].map { app.buttons[$0].firstMatch }.filter(\.exists).map(\.frame.minY).min() ?? .infinity, keyboardTop(app))
            if field.exists, field.frame.maxY < bar - 6, field.frame.minY > 20 { break }
            scroll(app, by: field.exists && field.frame.minY <= 20 ? -0.12 : 0.12)
        }
        let there = field.exists && field.isHittable
        log("\(name) is \(there ? "in reach at \(field.frame)" : "out of reach")")
        return there
    }

    /// The App Analytics page of a new install. Nobody answers it here.
    @MainActor
    func testFirst() {
        XCUIDevice.shared.orientation = .portrait
        let app = XCUIApplication(bundleIdentifier: "com.local.ammy")
        app.launch()
        _ = app.buttons["Don’t Share"].firstMatch.waitForExistence(timeout: 20)
        pause(2.5)
        around(app, "page")
        if ways.count > 1 { hold(.landscapeLeft); scroll(app, by: 0.6); capture(app, "page-left-scrolled"); hold(.portrait) }
        app.terminate()
    }

    /// iOS's question about Apple Music, and the row at the top after a no.
    @MainActor
    func testAccess() {
        let app = launch(song)
        if springboard.alerts.firstMatch.waitForExistence(timeout: 15) { around(app, "access-question") } else { log("no question about Apple Music") }
        hold(.portrait)
        answerSystemQuestion(["Don’t Allow", "Don't Allow"], wait: 2)
        around(app, "access-denied")
        hold(.portrait)
        app.terminate()
    }

    /// The main screen while Ammy sends, its end, History without entries, and the version's menu.
    @MainActor
    func testMain() {
        let app = sending()
        around(app, "main")
        hold(.portrait); scroll(app, by: 0.5, times: 2)
        around(app, "main-end")
        for (tag, to) in each {
            hold(to); toTop(app)
            scroll(app, by: 0.3); capture(app, "main-scrolled-\(tag)")
            scroll(app, by: 0.5, times: 2); capture(app, "main-bottom-\(tag)"); places(app, "main-bottom-\(tag)")
            menu(of: app.staticTexts["Version"].firstMatch.exists ? app.staticTexts["Version"].firstMatch : app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH 'Version'")).firstMatch, in: app, "version-menu-\(tag)")
        }
        hold(.portrait)
        if tap(["History"], in: app) { around(app, "history-empty"); hold(.portrait); back(app) }
        // The whole way there and back on the side, where the page's copy of the bar shows.
        if ways.count > 1 {
            hold(.landscapeLeft); toTop(app)
            let history = app.buttons["History"].firstMatch
            if reach(history, in: app, "History") { history.tap(); pause(2); capture(app, "history-empty-left-pushed"); back(app); capture(app, "main-left-returned"); places(app, "main-left-returned") }
            hold(.portrait)
        }
        app.terminate()
    }

    /// A tap on Key while the address is edited, after the drag that brings Key over the keyboard or the buttons.
    @MainActor
    private func tapKey(_ app: XCUIApplication, _ tag: String) {
        let key = app.secureTextFields["Key"].firstMatch
        func top() -> CGFloat { min(keyboardTop(app), ["Stop", "Restart"].map { app.buttons[$0].firstMatch }.filter(\.isHittable).map(\.frame.minY).min() ?? .infinity) }
        let window = app.windows.firstMatch
        log("KEY \(tag): Key is at \(key.exists ? "\(key.frame)" : "nowhere"), the keyboard or the buttons start at \(top())")
        for _ in 0..<4 where !key.exists || key.frame.maxY > top() - 2 {
            let from = window.coordinate(withNormalizedOffset: CGVector(dx: 0.03, dy: 0)).withOffset(CGVector(dx: 0, dy: min(top(), window.frame.height) - 24))
            from.press(forDuration: 0.05, thenDragTo: from.withOffset(CGVector(dx: 0, dy: -60)), withVelocity: .slow, thenHoldForDuration: 0.2); pause(0.8)
        }
        guard key.exists else { log("KEY \(tag): no Key field"); return }
        log("KEY \(tag): the tap is next, Key is at \(key.frame), over it starts \(top())")
        key.tap(); pause(1.5)
        let on = { (field: XCUIElement) in (field.value(forKey: "hasKeyboardFocus") as? Bool) == true }
        log("KEY \(tag): after the tap Key \(on(key) ? "has" : "DOESN'T HAVE") the keyboard, Address \(on(app.textFields["Address"].firstMatch) ? "has" : "hasn't")")
        capture(app, "key-tapped-\(tag)"); places(app, "key-tapped-\(tag)")
    }

    /// Editing the URL and the key while Ammy sends, so that Stop and Restart are both there, and Start after Stop.
    @MainActor
    func testEditing() {
        let app = sending()
        for (tag, to) in each {
            hold(to); toTop(app)
            let url = app.textFields["Address"].firstMatch
            guard reachField(url, in: app, "the Address field") else { continue }
            edit(url, in: app); capture(app, "url-\(tag)"); places(app, "url-\(tag)")
            tapKey(app, "\(tag)-untyped")
            toTop(app); guard reachField(url, in: app, "the Address field after Key") else { continue }
            url.tap(); pause(1.5)
            url.typeText("x"); pause(1); capture(app, "url-typed-\(tag)"); places(app, "url-typed-\(tag)")
            tapKey(app, tag)
            toTop(app); guard reachField(url, in: app, "the Address field again") else { continue }
            url.tap(); pause(1.5)
            url.typeText("\n"); pause(1.5); capture(app, "key-\(tag)"); places(app, "key-\(tag)")
            let key = app.secureTextFields["Key"].firstMatch
            if key.exists { key.typeText("\n"); pause(1.5) }
            toTop(app); capture(app, "edited-\(tag)"); places(app, "edited-\(tag)")
        }
        if ways.count > 1 {
            hold(.portrait); toTop(app)
            edit(app.textFields["Address"].firstMatch, in: app); capture(app, "url-turned-upright"); places(app, "url-turned-upright")
            hold(.landscapeLeft); capture(app, "url-turned-left"); places(app, "url-turned-left")
            hold(.landscapeRight); capture(app, "url-turned-right"); places(app, "url-turned-right")
            hold(.portrait); capture(app, "url-turned-again"); places(app, "url-turned-again")
            app.textFields["Address"].firstMatch.typeText("\n"); pause(1)
            let key = app.secureTextFields["Key"].firstMatch
            if key.exists { key.typeText("\n"); pause(1.5) }
        }
        hold(.portrait); toTop(app)
        if tap(["Stop"], in: app) { around(app, "stopped") }
        hold(.portrait)
        app.terminate()
    }

    /// The simulator's first connection, before the tests that show Ammy sending. An uninstall after it takes away what History then has.
    @MainActor
    func testConnect() { sending().terminate() }

    /// A turn while the address is edited: the field keeps the keyboard and what was typed, and it's in sight each way. Then the keyboard closes on a side and the buttons are back, and then Stop, each way.
    @MainActor
    func testTurnTyping() {
        let app = sending()
        let window = app.windows.firstMatch, address = app.textFields["Address"].firstMatch
        guard reachField(address, in: app, "the Address field") else { app.terminate(); return }
        edit(address, in: app)
        for (tag, to) in [("upright", UIDeviceOrientation.portrait), ("left", .landscapeLeft), ("right", .landscapeRight), ("again", .portrait)] {
            hold(to); pause(1)
            guard app.keyboards.firstMatch.exists else { log("TURN \(tag): THE KEYBOARD CLOSED"); capture(app, "turn-typing-\(tag)"); break }
            let before = "\(address.value ?? "")".count
            app.typeText("x"); pause(1)
            let frame = address.frame, top = [app.keyboards.firstMatch, app.buttons["Passwords"].firstMatch].filter(\.exists).map(\.frame.minY).min() ?? window.frame.height
            log("TURN \(tag): Address \((address.value(forKey: "hasKeyboardFocus") as? Bool) == true ? "has" : "DOESN'T HAVE") the keyboard and \("\(address.value ?? "")".count - before) letter more, at \(frame.minY) to \(frame.maxY), what covers the page starts at \(top), so it's \(frame.minY >= 0 && frame.maxY <= top + 0.5 ? "in sight" : "NOT IN SIGHT")")
            capture(app, "turn-typing-\(tag)"); places(app, "turn-typing-\(tag)")
        }
        hold(.landscapeLeft); pause(0.5)
        for _ in 0..<2 where app.keyboards.firstMatch.exists { app.typeText("\n"); pause(1.5) }
        log("TURN closed: the keyboard is \(app.keyboards.firstMatch.exists ? "STILL THERE" : "gone")")
        capture(app, "turn-closed-left"); places(app, "turn-closed-left")
        hold(.portrait); toTop(app)
        if tap(["Stop"], in: app) { around(app, "stopped") }
        hold(.portrait)
        app.terminate()
    }

    /// A tap on Key while Address is edited, before and after a letter is typed, on both sides and upright. Each finger goes to a place on the screen, so XCUITest doesn't scroll to a field by itself.
    @MainActor
    func testKeyTaps() {
        for (tag, to) in [("left", UIDeviceOrientation.landscapeLeft), ("right", .landscapeRight), ("upright", .portrait)] {
            for typed in [false, true] {
                let name = "\(tag)-\(typed ? "typed" : "untyped")", app = sending()
                hold(to); pause(1)
                let window = app.windows.firstMatch, size = window.frame.size
                let address = app.textFields["Address"].firstMatch, key = app.secureTextFields["Key"].firstMatch
                func at(_ x: CGFloat, _ y: CGFloat) -> XCUICoordinate { window.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: x, dy: y)) }
                // In the row and beside its text, where a drag scrolls the page.
                func drag(_ by: CGFloat) {
                    let x = address.exists ? address.frame.minX - 5 : size.width * 0.12
                    at(x, by < 0 ? 140 : 60).press(forDuration: 0.05, thenDragTo: at(x, (by < 0 ? 140 : 60) + by), withVelocity: .slow, thenHoldForDuration: 0.4); pause(0.8)
                }
                // Where what covers the page begins: the keyboard with its row for passwords, and upright the bar on it, 32 pt over its buttons.
                func top() -> CGFloat {
                    let board = [app.keyboards.firstMatch, app.buttons["Passwords"].firstMatch].filter(\.exists).map(\.frame.minY).min() ?? size.height
                    let bar = to == .portrait ? (["Stop", "Restart"].map { app.buttons[$0].firstMatch }.filter(\.exists).map(\.frame.minY).min() ?? .infinity) - 32 : .infinity
                    return min(board, bar)
                }
                func keyboardIsFor(_ field: XCUIElement) -> Bool { field.exists && (field.value(forKey: "hasKeyboardFocus") as? Bool) == true }
                for _ in 0..<8 where !address.exists || address.frame.maxY > size.height * 0.62 || address.frame.minY < 24 { drag(address.exists && address.frame.minY < 24 ? 50 : -50) }
                guard address.exists else { log("KEY \(name): no Address field"); app.terminate(); continue }
                at(address.frame.midX, address.frame.midY).tap(); pause(1.8)
                tap(["Continue"], in: app, wait: 0.5)
                if typed { app.typeText("x"); pause(1) }
                log("KEY \(name): Address \(keyboardIsFor(address) ? "has" : "DOESN'T HAVE") the keyboard at \(address.frame), Key is at \(key.exists ? "\(key.frame)" : "nowhere"), and the page is covered from \(top())")
                capture(app, "address-\(name)")
                var drags = 0
                while drags < 8, !key.exists || key.frame.maxY > top() - 2 { drag(-40); drags += 1 }
                guard key.exists else { log("KEY \(name): no Key field after \(drags) drags"); app.terminate(); continue }
                log("KEY \(name): after \(drags) drags Key is at \(key.frame), the page is covered from \(top()), Address \(keyboardIsFor(address) ? "has" : "hasn't") the keyboard")
                capture(app, "reached-\(name)")
                at(key.frame.midX, key.frame.midY).tap(); pause(1.8)
                let moved = keyboardIsFor(key)
                log("KEY \(name): the tap on Key \(moved ? "WORKED" : "DIDN'T WORK"), Key is at \(key.exists ? "\(key.frame)" : "nowhere"), Address \(keyboardIsFor(address) ? "has" : "hasn't") the keyboard")
                capture(app, "key-\(name)"); places(app, "key-\(name)")
                if moved { app.typeText("k"); pause(0.8); log("KEY \(name): Key holds \("\(key.value ?? "nothing")".count) characters after one") }
                app.terminate()
            }
        }
        hold(.portrait)
    }

    /// A receiver that isn't there: the row at the top, the alert, and History with entries.
    @MainActor
    func testFailure() {
        let app = launch(["-relay_endpoint", "https://127.0.0.1:9/now-playing"] + song)
        let row = app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH 'Connection Failed'")).firstMatch
        let deadline = Date().addingTimeInterval(60)
        while !row.exists && Date() < deadline { answerSystemQuestion(["Allow", "OK"], wait: 0.5) }
        around(app, "failed-row"); hold(.portrait)
        if tap(["Try Again"], in: app) {
            if app.alerts.firstMatch.waitForExistence(timeout: 30) { around(app, "failed-alert") } else { log("no alert") }
            hold(.portrait)
            tap(["Cancel", "OK"], in: app)
        }
        for _ in 0..<9 where tap(["Start"], in: app, wait: 4, rest: 0.5) {
            _ = app.alerts.firstMatch.waitForExistence(timeout: 30)
            tap(["Cancel", "OK"], in: app, rest: 1)
        }
        if tap(["History"], in: app) {
            around(app, "history")
            hold(.portrait); scroll(app, by: 0.25)
            around(app, "history-middle")
            for (tag, to) in each {
                hold(to); toTop(app)
                if tap(["Clear"], in: app) { capture(app, "clear-\(tag)"); places(app, "clear-\(tag)"); tapAt(app, 0.2, 0.9) }
                menu(of: app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH 'Connection Refused'")).firstMatch, in: app, "entry-menu-\(tag)")
            }
            if ways.count > 1 { hold(.landscapeLeft); tap(["Failures"], in: app); capture(app, "history-failures-left"); scroll(app, by: 0.5, times: 4); capture(app, "history-end-left") }
        }
        hold(.portrait)
        app.terminate()
    }

    /// An empty URL, an address without a scheme with the question about HTTPS, and one that can't be used.
    @MainActor
    func testAddresses() {
        var app = launch(["-relay_endpoint", ""] + song)
        pause(2)
        around(app, "empty"); hold(.portrait)
        app.terminate()
        // Typed, because Ammy starts by itself with an address that comes as an argument.
        app = launch(["-relay_endpoint", ""] + song)
        pause(2)
        let url = app.textFields["Address"].firstMatch
        if reachField(url, in: app, "the Address field") {
            edit(url, in: app); url.typeText("example.com\n"); pause(1)
            let key = app.secureTextFields["Key"].firstMatch
            if key.exists { key.typeText("\n"); pause(1.5) }
        }
        toTop(app)
        if tap(["Start"], in: app) {
            if app.alerts.firstMatch.waitForExistence(timeout: 10) { around(app, "https-alert") } else { log("no question about HTTPS") }
            hold(.portrait); tap(["Cancel"], in: app)
        }
        app.terminate()
        app = launch(["-relay_endpoint", "http://example.com"] + song)
        pause(3)
        around(app, "url-problem"); hold(.portrait)
        app.terminate()
    }

    /// The scanner's sheet in the lab's own build: with no camera, and with a gray picture in the camera's place.
    @MainActor
    func testScanner() {
        for (name, extra) in [("scanner", [String]()), ("camera", ["-labCamera"])] {
            let app = launch(["-relay_endpoint", ""] + song + extra)
            pause(2)
            let row = app.buttons["Scan QR Code"].firstMatch
            guard reach(row, in: app, "Scan QR Code") else { continue }
            row.tap(); pause(2.5)
            answerSystemQuestion(["Don’t Allow", "Don't Allow"], wait: 1)
            around(app, name); hold(.portrait)
            app.terminate()
        }
    }

    /// The lab's other choice: the buttons over the keyboard on an iPhone's side, as they are upright.
    @MainActor
    func testAbove() {
        let app = launch(["-relay_endpoint", ""] + song + ["-labAbove"])
        pause(2)
        for (tag, to) in each {
            hold(to); toTop(app)
            let url = app.textFields["Address"].firstMatch
            guard reachField(url, in: app, "the Address field") else { continue }
            edit(url, in: app); capture(app, "above-url-\(tag)"); places(app, "above-url-\(tag)")
            url.typeText("\n"); pause(1); capture(app, "above-key-\(tag)")
            let key = app.secureTextFields["Key"].firstMatch
            if key.exists { key.typeText("\n"); pause(1.5) }
        }
        hold(.portrait)
        app.terminate()
    }

    /// A field tapped after the address was edited, so that Restart is there before the keyboard comes up: where the field is then, and where Key is after Return. Upright, and twice right after a turn. At the largest text size on a Pro Max with iOS 27.2, the keyboard hid the address once (run 52934432061).
    @MainActor
    func testTapAgain() {
        let app = sending()
        let address = app.textFields["Address"].firstMatch, key = app.secureTextFields["Key"].firstMatch
        func say(_ field: XCUIElement, _ when: String) {
            guard field.exists else { log("AGAIN \(when): the field isn't on the page, so it's HIDDEN"); return }
            let top = ["Restart", "Stop", "Start"].map { app.buttons[$0].firstMatch }.filter(\.exists).map(\.frame.minY).min() ?? .infinity
            log("AGAIN \(when): \(field.label) is at \(field.frame.minY) to \(field.frame.maxY), the buttons start at \(top), the keyboard is \(app.keyboards.firstMatch.exists ? "up" : "down"), so it's \(field.frame.maxY <= top ? "in sight" : "HIDDEN")")
        }
        for (round, onKey) in [false, false, true, false, true, false, true, false].enumerated() {
            let turned = ways.count > 1 && (round == 3 || round == 4)
            if turned { hold(.landscapeLeft); pause(1) }
            hold(.portrait); toTop(app)
            let field = onKey ? key : address, name = "\(round)\(turned ? " after a turn" : "")"
            guard reachField(field, in: app, "the field") else { continue }
            field.tap(); pause(0.5); say(field, "\(name) tapped"); pause(1.5); say(field, "\(name) two seconds later")
            capture(app, "again-\(round)")
            field.typeText("x"); pause(1.2); say(field, "\(name) typed")
            field.typeText("\n"); pause(1.5)
            if !onKey, key.exists { say(key, "\(name) on Key after Return"); capture(app, "again-return-\(round)"); key.typeText("\n"); pause(1.5) }
        }
        app.terminate()
    }

    /// The popup at a large text size, with the row right above the buttons and then at the page's top, on each side, and turned while it's open. All of it has to be in the window.
    @MainActor
    func testPopupRoom() {
        let app = sending()
        let text = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Connected to'")).firstMatch
        let row = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Status'")).firstMatch
        func say(_ name: String) {
            let bubble = app.popovers.firstMatch, window = app.windows.firstMatch.frame
            let whole = text.exists && bubble.exists && window.contains(bubble.frame) && window.contains(text.frame)
            log("ROOM \(name): \(text.exists ? (whole ? "whole" : "CUT OFF") : "NONE"), the bubble is at \(bubble.exists ? "\(bubble.frame.integral)" : "nowhere"), its text at \(text.exists ? "\(text.frame.integral)" : "nowhere"), the row at \(row.exists ? "\(row.frame.integral)" : "nowhere"), the window is \(window.size)")
            capture(app, "room-\(name)")
        }
        /// Drags the page slowly, from above the buttons and with a stop at the end, until the row is right above them or, for "high", at the page's top.
        func bring(_ place: String) {
            var last: CGFloat?
            for _ in 0..<8 {
                let window = app.windows.firstMatch, height = window.frame.height, bar = app.buttons["Stop"].firstMatch.frame.minY
                guard row.exists else { log("ROOM the row isn't in the page"); return }
                let frame = row.frame, top: CGFloat = window.frame.width > height ? 8 : height > 700 ? 70 : 30
                let up = place == "high" ? frame.minY - top : frame.maxY - (bar - 6)
                // iOS takes a drag of about 10 pt or less for a finger at rest. It moves nothing, and on the Version row it opens the Copy menu, so that the tap on Status only closes that.
                if abs(up) < 14 || (place == "low" && up < 0) { return }
                // At the page's end nothing moves any more. More drags there are half a second on the Version row each, which opens its Copy menu, and the tap on Status then only closes that.
                if let last, abs(last - frame.minY) < 2 { log("ROOM the page's end is reached, the row is at \(frame.integral)"); return }
                last = frame.minY
                // Upright, iOS 26 gives the page no touch from the bar's top down, and the bar starts well above its button.
                let from = up > 0 ? bar - (window.frame.width > height ? 14 : 60) : top + 30, to = min(max(from - up, top + 6), bar - 8)
                func at(_ y: CGFloat) -> XCUICoordinate { window.coordinate(withNormalizedOffset: CGVector(dx: 0.93, dy: y / height)) }
                at(from).press(forDuration: 0.05, thenDragTo: at(to), withVelocity: .slow, thenHoldForDuration: 0.4)
                pause(0.8)
            }
        }
        /// Taps the row where it isn't behind the buttons.
        @discardableResult
        func open() -> Bool {
            guard row.exists else { log("ROOM no row to tap"); return false }
            // A slow drag that starts on the row counts as a tap on it, and a second tap would close the popup.
            if text.exists { log("ROOM the drag had opened it"); return true }
            let frame = row.frame, end = min(frame.maxY, app.buttons["Stop"].firstMatch.frame.minY - 4), start = max(frame.minY, 4)
            guard end - start > 24 else { log("ROOM the row is behind the buttons, at \(frame.integral)"); return false }
            let copy = app.descendants(matching: .any).matching(NSPredicate(format: "label == 'Copy'")).firstMatch
            log("ROOM the Copy menu is \(copy.exists ? "OPEN" : "closed") before the tap, the row at \(frame.integral)")
            row.coordinate(withNormalizedOffset: CGVector(dx: 0.12, dy: ((start + end) / 2 - frame.minY) / frame.height)).tap(); pause(1.5)
            return true
        }
        for (tag, to) in each {
            for place in ["rest", "low", "high"] {
                hold(to); toTop(app)
                if place != "rest" { bring(place) }
                guard open() else { continue }
                say("\(place)-\(tag)")
                if text.exists { dismissQuestion(app) }
                if text.exists { log("ROOM \(place)-\(tag): STILL OPEN") }
            }
        }
        hold(.portrait); toTop(app); bring("low")
        open(); say("turn-0-upright")
        for (tag, to) in [("1-left", UIDeviceOrientation.landscapeLeft), ("2-right", .landscapeRight), ("3-upright", .portrait)] { hold(to); say("turn-\(tag)") }
        if text.exists { dismissQuestion(app) }
        log("ROOM after the turns: \(text.exists ? "STILL OPEN" : "closed")")
        // Opened on a side, and turned upright from there.
        hold(.landscapeLeft); toTop(app); bring("low")
        open(); say("side-0-left")
        for (tag, to) in [("1-upright", UIDeviceOrientation.portrait), ("2-left", .landscapeLeft)] { hold(to); say("side-\(tag)") }
        hold(.portrait)
        app.terminate()
    }

    /// Every word of the Status row, each way the phone is held, at the text size that's set. A row that's taller than its two lines has a broken word. The script stops the receiver when the log says so.
    @MainActor
    func testWords() {
        let app = sending()
        func word(_ word: String) -> XCUIElement { app.descendants(matching: .any).matching(NSPredicate(format: "label == 'Status, \(word)' OR (label == 'Status' AND value == '\(word)')")).firstMatch }
        func show(_ name: String) {
            for (tag, to) in each {
                hold(to); toTop(app)
                let cell = app.cells.containing(NSPredicate(format: "label BEGINSWITH 'Status'")).firstMatch, there = word(name)
                let button = app.buttons.matching(NSPredicate(format: "label == 'Status, More Info'")).firstMatch
                log("WORD \(name) \(tag): \(there.exists ? "there" : "MISSING"), the row is \(cell.exists ? "\(cell.frame)" : "nowhere"), the text \(there.exists ? "\(there.frame)" : "nowhere"), the button \(button.exists ? "\(button.frame)" : "isn't there")")
                capture(app, "word-\(name.lowercased())-\(tag)")
            }
            hold(.portrait)
        }
        show("Connected")
        log("WORDS stop the receiver")
        if word("Reconnecting").waitForExistence(timeout: 100) { show("Reconnecting") } else { log("WORD Reconnecting never came") }
        toTop(app)
        if tap(["Stop"], in: app) { pause(1.5); show("Disconnected") } else { log("WORD no Stop to tap") }
        app.terminate()
    }

    /// Stop and Start again and again, and how many of the taps never come to Ammy. One on Stop didn't, upright on an iPhone SE with iOS 27.2, after a turn and a pull on the page, while Ammy was reconnecting (run 52991514171).
    /// LAB_STOPS says what comes before each tap on Stop. "turn" is a turn to a side and back and a pull, "pull" is the pull alone, "none" is neither. "reconnecting" is a turn and a pull while the receiver is away, which the script stops and starts when the log says so.
    /// With LAB_TAP "center" the taps go to the middle of the button's frame, as a finger does. Without it XCUITest picks the point, by asking accessibility what's there, and Ammy's glass buttons are hidden from accessibility behind a copy that takes no touch.
    @MainActor
    func testStops() {
        let before = environment["LAB_STOPS"] ?? "none", app = sending()
        let stop = app.buttons["Stop"].firstMatch, start = app.buttons["Start"].firstMatch
        let reconnecting = app.descendants(matching: .any).matching(NSPredicate(format: "label == 'Status, Reconnecting' OR (label == 'Status' AND value == 'Reconnecting')")).firstMatch
        let isAtCenter = environment["LAB_TAP"] == "center"
        var taps = 0, lost = 0
        /// Taps a button until the other one is there, three times at most.
        func press(_ button: XCUIElement, _ name: String, until other: XCUIElement, _ round: Int) {
            guard button.waitForExistence(timeout: 15) else { log("TAP \(round) \(name): the button isn't there"); return }
            for attempt in 1...3 {
                let frame = button.frame, isHittable = button.isHittable, at = Date()
                if isAtCenter { button.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap() } else { button.tap() }
                taps += 1
                if other.waitForExistence(timeout: 5) { log("TAP \(round) \(name): came in try \(attempt), seen after \(String(format: "%.1f", Date().timeIntervalSince(at))) s"); break }
                lost += 1
                log("TAP \(round) \(name): LOST in try \(attempt), the button is at \(frame), hittable: \(isHittable), a keyboard: \(app.keyboards.firstMatch.exists)")
                capture(app, "lost-\(before)-\(round)-\(name.lowercased())-\(attempt)")
            }
            pause(1.5)
        }
        for round in 1...(before == "reconnecting" ? 8 : 12) {
            if before == "reconnecting" {
                log("WORDS stop the receiver")
                if !reconnecting.waitForExistence(timeout: 100) { log("TAP \(round): Reconnecting never came") }
            }
            if before == "turn" || before == "reconnecting" { hold(round % 2 == 0 ? .landscapeLeft : .landscapeRight); hold(.portrait) }
            if before != "none" { toTop(app) }
            press(stop, "Stop", until: start, round)
            if before == "reconnecting" { log("WORDS start the receiver"); pause(8) }
            press(start, "Start", until: stop, round)
            pause(2)
        }
        log("TAPS \(before)\(isAtCenter ? " at the center" : ""): \(lost) of \(taps) lost")
        app.terminate()
    }

    /// What VoiceOver and XCUITest find where Ammy's buttons are, for each way of giving the buttons to VoiceOver that LAB_BARS names. Ammy logs what's found down two lines of the window (`LabHitTest.swift` in the lab's Ammy). Each way is tried at rest and after a short drag, which puts another row behind the button.
    @MainActor
    func testHitPoints() {
        for bar in (environment["LAB_BARS"] ?? "0").split(separator: ",").map(String.init) {
            let app = sending(["-labHitTest", "YES", "-labBar", bar])
            let stop = app.buttons["Stop"].firstMatch, start = app.buttons["Start"].firstMatch, window = app.windows.firstMatch
            func center(_ button: XCUIElement) { button.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap() }
            for place in ["rest", "dragged"] {
                if place == "dragged" {
                    window.coordinate(withNormalizedOffset: CGVector(dx: 0.93, dy: 0.45)).press(forDuration: 0, thenDragTo: window.coordinate(withNormalizedOffset: CGVector(dx: 0.93, dy: 0.33)), withVelocity: .slow, thenHoldForDuration: 0.5)
                }
                // Ammy's probe looks every two seconds.
                pause(5)
                for way in ["picked", "center"] {
                    guard stop.waitForExistence(timeout: 10) else { log("BAR \(bar) \(place): no Stop"); break }
                    log("BAR \(bar) \(place) \(way): Stop is at \(stop.frame), hittable: \(stop.isHittable)")
                    if way == "picked" { stop.tap() } else { center(stop) }
                    let came = start.waitForExistence(timeout: 6)
                    log("BAR \(bar) \(place) \(way): \(came ? "came" : "LOST")")
                    if way == "picked" { capture(app, "bar-\(bar)-\(place)") }
                    if came { pause(4); center(start); _ = stop.waitForExistence(timeout: 10); pause(4) }
                }
            }
            app.terminate()
        }
    }

    /// What a double tap of VoiceOver does on Stop and on Start. The lab's Ammy makes VoiceOver's call every eight seconds and logs it, so the test only waits.
    @MainActor
    func testActivate() {
        for bar in (environment["LAB_BARS"] ?? "0").split(separator: ",").map(String.init) {
            let app = sending(["-labActivate", "YES", "-labBar", bar])
            pause(45); capture(app, "activate-\(bar)")
            app.terminate()
        }
    }

    /// The tap on Status that opened nothing at the page's end, on the largest iPhone with iOS 27.2 at the largest text size. A short drag with a stop at its end can hold the Version row long enough for its Copy menu, and a tap then only closes the menu.
    @MainActor
    func testHighTap() {
        let app = sending(), window = app.windows.firstMatch, height = window.frame.height
        let text = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Connected to'")).firstMatch
        let row = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Status'")).firstMatch
        let copy = app.descendants(matching: .any).matching(NSPredicate(format: "label == 'Copy'")).firstMatch
        func drag(from: CGFloat, by: CGFloat) {
            func at(_ y: CGFloat) -> XCUICoordinate { window.coordinate(withNormalizedOffset: CGVector(dx: 0.93, dy: y / height)) }
            at(from).press(forDuration: 0.05, thenDragTo: at(from - by), withVelocity: .slow, thenHoldForDuration: 0.4); pause(0.8)
        }
        for (name, short) in [("long", 0), ("short", 1), ("long-again", 0), ("short-again", 1)] {
            toTop(app)
            let from = app.buttons["Stop"].firstMatch.frame.minY - 60
            for _ in 1...2 { drag(from: from, by: 400) }
            for _ in 0..<short { drag(from: from, by: 10) }
            let menu = copy.exists
            capture(app, "high-\(name)-before")
            row.coordinate(withNormalizedOffset: CGVector(dx: 0.12, dy: 0.5)).tap(); pause(1.5)
            log("HIGH \(name): the Copy menu was \(menu ? "OPEN" : "closed") before the tap, the popup is \(text.exists ? "there" : "NOT THERE"), the row at \(row.frame.integral)")
            capture(app, "high-\(name)-after")
            if text.exists { dismissQuestion(app) }
        }
        app.terminate()
    }

    /// On a side with the keyboard up for Key: where both fields are after each drag, at once and a second and a half later. In testEditing the page seemed to go back to Key by itself, on the largest iPhone with iOS 27.2.
    @MainActor
    func testSideDrags() {
        let app = sending(), window = app.windows.firstMatch
        let address = app.textFields["Address"].firstMatch, key = app.secureTextFields["Key"].firstMatch
        func y(_ field: XCUIElement) -> String { field.exists ? String(format: "%.0f", field.frame.minY) : "gone" }
        for (tag, to) in each where tag != "upright" {
            hold(to); toTop(app)
            guard reachField(address, in: app, "the Address field") else { continue }
            edit(address, in: app); tapKey(app, "\(tag)-drags")
            log("DRAG \(tag) start: Address \(y(address)), Key \(y(key)), the keyboard from \(keyboardTop(app))")
            let size = window.frame.size, limit = keyboardTop(app) - 12
            func at(_ y: CGFloat) -> XCUICoordinate { window.coordinate(withNormalizedOffset: CGVector(dx: 88 / size.width, dy: y / size.height)) }
            for (step, by) in ([50, 50, 50, 50, -50, -50, 50, 100, -30, 30] as [CGFloat]).enumerated() {
                let from: CGFloat = by > 0 ? 35 : limit
                at(from).press(forDuration: 0.03, thenDragTo: at(from + by), withVelocity: .default, thenHoldForDuration: 0.1)
                let now = "Address \(y(address)), Key \(y(key))"
                pause(1.5)
                log("DRAG \(tag) \(step + 1) by \(Int(by)): \(now), later Address \(y(address)), Key \(y(key)), the keyboard from \(keyboardTop(app))")
            }
            capture(app, "side-drags-\(tag)")
            let done = app.keyboards.buttons["done"].firstMatch
            if done.exists { done.tap(); pause(1.5) }
        }
        hold(.portrait)
        app.terminate()
    }

    /// The popup behind Status, each way the phone is held, and what a turn does to one that's open.
    @MainActor
    func testPopup() {
        let app = sending()
        let text = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Connected to'")).firstMatch
        let row = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Status'")).firstMatch
        func say(_ name: String) {
            let bubble = app.popovers.firstMatch
            log("POPUP \(name): \(text.exists ? "'\(text.label)' at \(text.frame)" : "NONE"), the bubble is at \(bubble.exists ? "\(bubble.frame)" : "nowhere"), the row at \(row.exists ? "\(row.frame)" : "nowhere"), the window is \(app.windows.firstMatch.frame)")
            capture(app, "popup-\(name)")
        }
        func open() { row.coordinate(withNormalizedOffset: CGVector(dx: 0.12, dy: 0.5)).tap(); pause(1.5) }
        for (tag, to) in each {
            hold(to); toTop(app)
            guard reach(row, in: app, "the Status row") else { continue }
            capture(app, "popup-before-\(tag)")
            open(); say("open-\(tag)")
            if text.exists { dismissQuestion(app) }
            log("POPUP \(tag): \(text.exists ? "STILL OPEN" : "closed")")
        }
        hold(.portrait); toTop(app)
        guard reach(row, in: app, "the Status row") else { return }
        open(); say("turn-0-upright")
        for (tag, to) in [("1-left", UIDeviceOrientation.landscapeLeft), ("2-right", .landscapeRight), ("3-upright", .portrait)] { hold(to); say("turn-\(tag)") }
        if text.exists { dismissQuestion(app) }
        log("POPUP after the turns: \(text.exists ? "STILL OPEN" : "closed")")
        toTop(app)
        if reach(row, in: app, "the Status row") { open(); say("again") }
        app.terminate()
    }

    /// LAB_LISTS are numbers of endpoints, as "1,2,3,4,6". "3r" has one that reconnects, "2l" one with a long name. For each: how the list under Status starts, what a tap does on the row's left end, its middle and its arrow, and the page upright and on both sides.
    @MainActor
    func testList() {
        let others = ["Issun on MacBook Pro", "Issun on Steam Deck", "Issun on Work Laptop", "Issun on Living Room PC", "Issun on Surface Pro"]
        for list in (environment["LAB_LISTS"] ?? "1,2,3,4").split(separator: ",").map(String.init) {
            let count = Int(list.filter(\.isNumber)) ?? 1
            var more = others.prefix(count - 1).map { $0 + "=Connected" }
            if list.hasSuffix("r") { more[more.count - 1] = others[count - 2] + "=Reconnecting" }
            if list.hasSuffix("l") { more[0] = "Issun on The Computer in the Living Room Upstairs=Connected" }
            var app = listed(more, forget: true)
            let row = app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH 'Status'")).firstMatch
            func rows() -> [String] {
                elements(app).filter { $0.elementType == .cell && !$0.frame.isEmpty }.map { cell in
                    var words: [String] = []
                    func walk(_ element: any XCUIElementSnapshot) { if !element.label.isEmpty { words.append(element.label + (element.value.map { " [\($0)]" } ?? "")) }; element.children.forEach(walk) }
                    walk(cell); return "\(Int(cell.frame.minY))-\(Int(cell.frame.maxY)) \(words.joined(separator: " / "))"
                }
            }
            func say(_ name: String) {
                let names = app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH 'Issun on'")).count
                log("LIST \(list) \(name): \(row.exists ? "'\(row.label)' value '\(String(describing: row.value ?? ""))' type \(row.elementType.rawValue) at \(row.frame.integral)" : "NO ROW"), \(names) names")
                capture(app, "list-\(list)-\(name)")
            }
            for (tag, to) in each {
                hold(to); toTop(app)
                guard reach(row, in: app, "the Status row") else { say("lost-\(tag)"); continue }
                say("start-\(tag)"); rows().forEach { log("LIST \(list) \(tag) row \($0)") }
                if tag == "upright" {
                    // A tap on each part of the row opens or closes the list.
                    for (part, x) in [("left", 0.08), ("middle", 0.5), ("arrow", 0.96)] {
                        let cell = app.cells.containing(NSPredicate(format: "label BEGINSWITH 'Status'")).firstMatch
                        (cell.exists ? cell : row).coordinate(withNormalizedOffset: CGVector(dx: x, dy: 0.5)).tap(); pause(1.2)
                        say("tapped-\(part)")
                    }
                }
            }
            hold(.portrait)
            // The choice stays after a restart. The three taps have left the list the other way round.
            app.terminate(); app = listed(more, forget: false); toTop(app); say("restarted"); app.terminate()
        }
    }

    /// Ammy with more endpoints than the one it has, which only the lab's build takes.
    @MainActor
    private func listed(_ more: [String], forget: Bool) -> XCUIApplication {
        let app = launch(["-relay_endpoint", endpoint, "-labEndpoints", more.joined(separator: "|"), "-labForget", forget ? "YES" : "NO"] + song)
        let connected = app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS 'Connected' OR (label == 'Status' AND value CONTAINS 'Connected')")).firstMatch
        for attempt in 1...4 {
            let deadline = Date().addingTimeInterval(45)
            while !connected.exists && Date() < deadline { answerSystemQuestion(["Allow", "OK"], wait: 0.5) }
            if connected.exists { break }
            log("not connected in try \(attempt)")
            app.terminate(); pause(2); app.launch()
        }
        _ = app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS 'Cardi B'")).firstMatch.waitForExistence(timeout: 20)
        pause(2); return app
    }

    /// The Now Playing card at the text size that the script set, to put beside the Lock Screen's.
    @MainActor
    func testCard() {
        let app = sending()
        capture(app, "card"); places(app, "card")
        for row in app.cells.allElementsBoundByIndex.prefix(1) { log("CARD \(row.frame) '\(row.label)'") }
        app.terminate()
    }

    /// The largest text size: the main screen, its end, both buttons, and a field being edited.
    @MainActor
    func testLarge() {
        let app = sending()
        around(app, "large"); hold(.portrait)
        for (tag, to) in each.reversed() {
            hold(to); toTop(app)
            let url = app.textFields["Address"].firstMatch
            guard reachField(url, in: app, "the Address field") else { continue }
            edit(url, in: app); url.typeText("x"); pause(1); capture(app, "large-url-\(tag)"); places(app, "large-url-\(tag)")
            url.typeText("\n"); pause(1)
            let key = app.secureTextFields["Key"].firstMatch
            if key.exists { key.typeText("\n"); pause(1.5) }
            capture(app, "large-edited-\(tag)"); places(app, "large-edited-\(tag)")
            scroll(app, by: 0.5, times: 6); capture(app, "large-end-\(tag)"); places(app, "large-end-\(tag)")
        }
        hold(.portrait)
        app.terminate()
    }
}
