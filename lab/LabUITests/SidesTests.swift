import XCTest

/// LAB (Dec 30, 2026): what the tests of Ammy, Nuzzle and Apple's own apps on an iPhone's side share.
class SidesCase: LabCase {
    /// At the leading edge, because a drag that starts on a slider moves it, and on a phone's side one in the middle would start on the buttons at the bottom.
    /// On the side of a phone with a Dynamic Island the rows start 82 pt from the edge, and a drag that starts farther out moved nothing there on the island's side.
    override func grip(in window: CGRect) -> CGFloat { window.width > window.height && window.width > 700 ? 88 / window.width : 0.03 }

    /// How the phone is held, one after the other: upright alone, to compare two builds, or upright, on both sides and upright again when LAB_SIDE is all.
    var ways: [(String, UIDeviceOrientation)] {
        environment["LAB_SIDE"] == "all" ? [("upright", .portrait), ("left", .landscapeLeft), ("right", .landscapeRight), ("again", .portrait)] : [("upright", .portrait)]
    }
    /// The same without the second time upright, for what has to be opened again each time.
    var each: [(String, UIDeviceOrientation)] { Array(ways.prefix(3)) }

    @MainActor
    func hold(_ to: UIDeviceOrientation) {
        if XCUIDevice.shared.orientation != to { turn(to) }
    }

    /// Where the bars, the buttons, the fields and the keyboard are.
    @MainActor
    func places(_ app: XCUIApplication, _ name: String) {
        let all = elements(app)
        let kinds: Set<XCUIElement.ElementType> = [.window, .navigationBar, .button, .textField, .secureTextField, .keyboard, .slider, .alert, .sheet, .searchField]
        var seen = Set<String>()
        let lines = all.filter { kinds.contains($0.elementType) && !$0.frame.isEmpty && ($0.elementType != .button || $0.label.count > 1) }.compactMap { element -> String? in
            let line = "\(element.elementType.rawValue) '\(element.label.prefix(28))' \(Int(element.frame.minX)) \(Int(element.frame.minY)) \(Int(element.frame.width))x\(Int(element.frame.height))"
            return seen.insert(line).inserted ? line : nil
        }
        log("PLACES \(name): " + lines.prefix(40).joined(separator: "; "))
    }

    /// A picture each way the phone is held.
    @MainActor
    func around(_ app: XCUIApplication, _ name: String) {
        for (tag, to) in ways {
            hold(to)
            capture(app, "\(name)-\(tag)")
            places(app, "\(name)-\(tag)")
        }
    }

    @MainActor
    func toTop(_ app: XCUIApplication) { scroll(app, by: -0.5, times: 3) }

    /// Where the keyboard starts, with the bar of suggestions over it.
    @MainActor
    func keyboardTop(_ app: XCUIApplication) -> CGFloat {
        guard app.keyboards.firstMatch.exists else { return .infinity }
        return [app.keyboards.firstMatch, app.buttons["Passwords"].firstMatch].filter(\.exists).map(\.frame.minY).min() ?? .infinity
    }

    /// On a side a drag up starts over the buttons, or over the keyboard. At the largest text size the buttons span the page, and iOS 26 gives the page no touch from the bar's top down.
    @MainActor
    override func scroll(_ app: XCUIApplication, by part: CGFloat, times: Int = 1) {
        let window = app.windows.firstMatch, frame = window.frame
        let bar = min(["Stop", "Start", "Restart", "Turn Off"].map { app.buttons[$0].firstMatch }.filter(\.exists).map(\.frame.minY).min() ?? .infinity, frame.width > frame.height ? keyboardTop(app) : .infinity)
        // Down, with the keyboard up on a side: from the page's top, because the middle of the screen is the keyboard's.
        if part < 0, frame.width > frame.height, keyboardTop(app) < frame.height {
            for _ in 0..<times {
                window.coordinate(withNormalizedOffset: CGVector(dx: grip(in: frame), dy: 0.08))
                    .press(forDuration: 0.03, thenDragTo: window.coordinate(withNormalizedOffset: CGVector(dx: grip(in: frame), dy: min(0.08 - part, (keyboardTop(app) - 12) / frame.height))), withVelocity: .default, thenHoldForDuration: 0.1)
                pause(0.5)
            }
            pause(1); return
        }
        guard part > 0, frame.width > frame.height, bar < frame.height else { super.scroll(app, by: part, times: times); return }
        let across = grip(in: frame), from = (bar - 10) / frame.height
        for _ in 0..<times {
            window.coordinate(withNormalizedOffset: CGVector(dx: across, dy: from))
                .press(forDuration: 0.03, thenDragTo: window.coordinate(withNormalizedOffset: CGVector(dx: across, dy: max(0.04, from - part))), withVelocity: .default, thenHoldForDuration: 0.1)
            pause(0.5)
        }
        pause(1)
    }

    /// The page's back button, whatever it says.
    @MainActor
    func back(_ app: XCUIApplication) {
        let button = app.navigationBars.buttons.firstMatch
        guard button.exists, button.isHittable else { log("no back button"); return }
        button.tap(); pause(1.5)
    }

    /// Drags the page until the element can be touched.
    @MainActor
    @discardableResult
    func reach(_ element: XCUIElement, in app: XCUIApplication, _ name: String) -> Bool {
        for _ in 0..<6 where !(element.exists && element.isHittable) { scroll(app, by: 0.22) }
        let there = element.exists && element.isHittable
        log("\(name) is \(there ? "in reach at \(element.frame)" : "out of reach")")
        return there
    }

    /// Touches and holds, for the menu.
    @MainActor
    func menu(of element: XCUIElement, in app: XCUIApplication, _ name: String) {
        guard element.exists else { log("nothing to hold for \(name)"); return }
        // By its place, because iOS 26 says that a row's text can't be touched.
        element.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).press(forDuration: 1.1); pause(1.5)
        capture(app, name)
        tapAt(app, 0.5, 0.06)
    }

    /// Taps the field, and closes the card about sliding to type that a new simulator's first keyboard comes with.
    @MainActor
    func edit(_ field: XCUIElement, in app: XCUIApplication) {
        guard field.exists else { log("no field"); return }
        field.tap(); pause(1.5)
        tap(["Continue"], in: app, wait: 0.5)
    }
}

/// Apple's own pages on an iPhone's side: where the wide Continue of a welcome page goes, and what is left of a page over the keyboard.
final class WelcomeTests: SidesCase {
    private static let apps = [("com.apple.mobilecal", "calendar"), ("com.apple.shortcuts", "shortcuts"), ("com.apple.mobileslideshow", "photos"), ("com.apple.Passwords", "passwords"), ("com.apple.news", "news"), ("com.apple.Health", "health"), ("com.apple.Fitness", "fitness"), ("com.apple.Maps", "maps"), ("com.apple.GenerativePlaygroundApp", "playground"), ("com.apple.DocumentsApp", "files"), ("com.apple.Bridge", "watch")]

    @MainActor
    func testWelcome() {
        for (bundle, name) in Self.apps {
            XCUIDevice.shared.orientation = .portrait
            let app = XCUIApplication(bundleIdentifier: bundle)
            app.launch()
            _ = app.wait(for: .runningForeground, timeout: 20)
            pause(5)
            answerSystemQuestion(Self.refusals, wait: 1)
            around(app, "welcome-\(name)")
            hold(.landscapeLeft)
            scroll(app, by: 0.3)
            capture(app, "welcome-\(name)-left-scrolled"); places(app, "welcome-\(name)-left-scrolled")
            hold(.portrait)
            app.terminate()
        }
    }

    /// Text fields: a new contact, a new event, and a search.
    @MainActor
    func testFields() {
        XCUIDevice.shared.orientation = .portrait
        let contacts = open("com.apple.MobileAddressBook")
        if tap(["Add", "add", "Create"], in: contacts, wait: 5) {
            edit(contacts.textFields.firstMatch, in: contacts)
            around(contacts, "field-contact")
            hold(.landscapeLeft)
            for word in ["Last name", "Company", "phone"] { let field = contacts.textFields[word].firstMatch; if field.exists, field.isHittable { field.tap(); pause(1); break } }
            capture(contacts, "field-contact-left-next"); places(contacts, "field-contact-left-next")
        }
        hold(.portrait); contacts.terminate()
        let search = open("com.apple.MobileAddressBook")
        if search.searchFields.firstMatch.waitForExistence(timeout: 5) {
            edit(search.searchFields.firstMatch, in: search)
            around(search, "field-search")
        }
        hold(.portrait); search.terminate()
        let calendar = open("com.apple.mobilecal")
        walkWelcome(calendar, wait: 2)
        if tap(["Add", "New Event", "add-plus-button"], prefixes: ["Add"], in: calendar, wait: 5) {
            edit(calendar.textFields.firstMatch, in: calendar)
            around(calendar, "field-event")
        }
        hold(.portrait); calendar.terminate()
    }
}
