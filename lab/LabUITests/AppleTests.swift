import XCTest

/// Apple's Photos and Files: the pointer over an item, Tab, the arrow keys and Return, a drag, and both apps on an iPhone on its side.
final class AppleTests: LabCase {
    @MainActor
    private func focused(_ app: XCUIApplication) -> String {
        let all = app.descendants(matching: .any).matching(NSPredicate(format: "hasFocus == true")).allElementsBoundByIndex.prefix(3)
        return all.isEmpty ? "nothing" : all.map { "\($0.elementType.rawValue) '\($0.label.prefix(40))' '\($0.identifier)' \($0.frame)" }.joined(separator: "; ")
    }

    @MainActor
    private func keys(_ app: XCUIApplication, _ tag: String, _ steps: [(String, String)]) {
        for (index, (name, key)) in steps.enumerated() {
            app.typeKey(key, modifierFlags: []); pause(1)
            log("\(tag) \(index + 1) \(name): focus on \(focused(app))")
            shot("\(tag)-\(index + 1)-\(name)")
        }
    }

    static let arrows = [("tab", "\t"), ("tab", "\t"), ("right", XCUIKeyboardKey.rightArrow.rawValue), ("right", XCUIKeyboardKey.rightArrow.rawValue), ("down", XCUIKeyboardKey.downArrow.rawValue), ("down", XCUIKeyboardKey.downArrow.rawValue), ("left", XCUIKeyboardKey.leftArrow.rawValue), ("return", XCUIKeyboardKey.return.rawValue)]

    @MainActor
    private func photos() -> XCUIApplication {
        let app = open("com.apple.mobileslideshow")
        walkWelcome(app, wait: 6)
        answerSystemQuestion(Self.refusals, wait: 1)
        capture(app, "photos")
        return app
    }

    @MainActor
    func testPhotosKeys() {
        let app = photos()
        let picture = app.images.allElementsBoundByIndex.first { $0.isHittable && $0.frame.width > 60 && $0.frame.minY > 150 }
        if let picture {
            log("pointer over '\(picture.label)' at \(picture.frame)")
            picture.hover(); pause(1.2); shot("photos-pointer")
            picture.rightClick(); pause(1.5); capture(app, "photos-secondary-click")
            app.typeKey(XCUIKeyboardKey.escape.rawValue, modifierFlags: []); pause(1)
        }
        keys(app, "photos-key", Self.arrows)
        capture(app, "photos-opened")
        app.terminate()
    }

    @MainActor
    private func lab(_ app: XCUIApplication) -> Bool {
        for label in ["Browse", "On My iPad", "On My iPhone", "Lab"] { tap([label], prefixes: [label], in: app, wait: 4) }
        let found = find(["Picture 1", "Picture 2"], prefixes: ["Picture 1", "Picture 2"], in: app, wait: 5)
        log("Files' folder: \(found.map { "'\($0.label)' \($0.frame)" } ?? "not found")")
        return found != nil
    }

    @MainActor
    func testFilesKeys() {
        let app = open("com.apple.DocumentsApp")
        walkWelcome(app, wait: 3)
        let there = lab(app)
        capture(app, "files")
        guard there, let item = find(["Picture 1"], prefixes: ["Picture 1"], in: app) else { return }
        item.hover(); pause(1.2); shot("files-pointer")
        item.rightClick(); pause(1.5); capture(app, "files-secondary-click")
        app.typeKey(XCUIKeyboardKey.escape.rawValue, modifierFlags: []); pause(1)
        keys(app, "files-key", Self.arrows)
        capture(app, "files-after-return")
        app.terminate()
    }

    /// Photographs a drag while the finger holds it: a second of holding lifts the photo.
    @MainActor
    func testPhotosDrag() {
        let app = photos()
        guard let picture = app.images.allElementsBoundByIndex.first(where: { $0.isHittable && $0.frame.width > 60 && $0.frame.minY > 150 }) else { return }
        let from = picture.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        let to = app.coordinate(withNormalizedOffset: CGVector(dx: 0.6, dy: 0.6))

        from.press(forDuration: 1, thenDragTo: to, withVelocity: .slow, thenHoldForDuration: 2)

        shot("photos-after-drag")
        app.terminate()
    }

    /// Both apps' grids upright and on each side.
    @MainActor
    func testSideways() {
        for (bundle, name) in [("com.apple.mobileslideshow", "photos"), ("com.apple.DocumentsApp", "files")] {
            XCUIDevice.shared.orientation = .portrait
            let app = open(bundle)
            walkWelcome(app, wait: 5)
            if name == "files" { _ = lab(app) }
            capture(app, "\(name)-portrait")
            XCUIDevice.shared.orientation = .landscapeLeft; pause(2.5)
            capture(app, "\(name)-landscape")
            app.swipeUp(velocity: .slow); pause(1.5)
            capture(app, "\(name)-landscape-scrolled")
            app.terminate()
        }
        XCUIDevice.shared.orientation = .portrait
    }

    /// Photos upright, scrolled, turned and turned back, and its Select both ways.
    @MainActor
    func testTurningPhotos() {
        turn(.portrait)
        let app = photos()
        scroll(app, by: -0.4, times: 4)
        capture(app, "photos-turn-1-portrait")
        turn(.landscapeLeft); capture(app, "photos-turn-2-left")
        turn(.portrait); capture(app, "photos-turn-3-portrait")
        if tap(["Select"], in: app) {
            let pictures = app.images.allElementsBoundByIndex.filter { $0.isHittable && $0.frame.width > 40 && $0.frame.minY > 200 }
            for picture in pictures.prefix(2) { picture.tap(); pause(0.7) }
            capture(app, "photos-select-portrait")
            turn(.landscapeLeft); capture(app, "photos-select-left")
        }
        turn(.portrait)
        app.terminate()
    }

    /// The same in a folder of sixty pictures in Files.
    @MainActor
    func testTurningFiles() {
        turn(.portrait)
        let app = open("com.apple.DocumentsApp")
        walkWelcome(app, wait: 3)
        for label in ["Browse", "On My iPhone", "Lab"] { tap([label], prefixes: [label], in: app, wait: 5) }
        capture(app, "files-turn-0-portrait")
        turn(.landscapeLeft); capture(app, "files-turn-0-left")
        turn(.portrait)
        scroll(app, by: 0.4, times: 3)
        capture(app, "files-turn-1-portrait")
        turn(.landscapeLeft); capture(app, "files-turn-2-left")
        scroll(app, by: 0.4); capture(app, "files-turn-2-left-scrolled"); scroll(app, by: -0.4)
        turn(.portrait); capture(app, "files-turn-3-portrait")
        if tap(["More"], prefixes: ["More"], in: app), tap(["Select"], in: app) {
            let pictures = app.cells.matching(NSPredicate(format: "label BEGINSWITH 'Picture'")).allElementsBoundByIndex.filter(\.isHittable)
            for picture in pictures.prefix(2) { picture.tap(); pause(0.7) }
            capture(app, "files-select-portrait")
            turn(.landscapeLeft); capture(app, "files-select-left")
        }
        turn(.portrait)
        app.terminate()
    }

    /// How iOS's own rows with a symbol look at the text size that's set: the first page of Settings, General, and the first page of Files.
    @MainActor
    func testRows() {
        let settings = open("com.apple.Preferences")
        pause(3); capture(settings, "rows-settings-1")
        for part in 2...5 { settings.swipeUp(velocity: .slow); pause(1.5); capture(settings, "rows-settings-\(part)") }
        for _ in 1...6 { settings.swipeDown() }
        let general = settings.descendants(matching: .any).matching(NSPredicate(format: "label == 'General'")).firstMatch
        var swipes = 0
        while !(general.exists && general.isHittable) && swipes < 6 { settings.swipeUp(velocity: .slow); swipes += 1 }
        if general.exists, general.isHittable {
            general.tap(); pause(3); capture(settings, "rows-general-1")
            for part in 2...3 { settings.swipeUp(velocity: .slow); pause(1.5); capture(settings, "rows-general-\(part)") }
        } else { log("no General row") }
        settings.terminate()
        let files = open("com.apple.DocumentsApp")
        pause(6); capture(files, "rows-files-1")
        let browse = files.buttons["Browse"].firstMatch
        if browse.exists { browse.tap(); pause(2); capture(files, "rows-files-2") }
        files.terminate()
    }
}
