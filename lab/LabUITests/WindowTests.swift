import XCTest

/// Albums on an iPad in a window made narrow by the grip in its corner: what's typed in the search field while the window changes, and the question before a delete.
final class WindowTests: LabCase {
    @MainActor
    func testNarrow() {
        let app = XCUIApplication(bundleIdentifier: "com.local.albums")
        app.launchArguments = ["-ShareLog", "NO", "-demoAlbumIDs", environment["LAB_ALBUMS"] ?? ""]
        app.launch()
        let cover = app.buttons.matching(identifier: "album with cover").firstMatch
        log("a cover came: \(cover.waitForExistence(timeout: 90))")
        pause(6)
        let search = app.searchFields.firstMatch
        log("the search field is \(search.exists ? "\(search.frame), \(search.isHittable ? "in reach" : "hidden")" : "missing")")
        if !(search.exists && search.isHittable) {
            // In the bar it can be a button.
            if !tap(["Search"], in: app, wait: 1) { app.swipeDown(velocity: .slow); pause(1) }
        }
        if search.exists { search.tap(); pause(1); search.typeText("pa"); pause(1) }
        capture(app, "window-1-wide-typed")
        // The keyboard covers the grip. Its Search key puts it away and leaves the search.
        app.typeText("\n"); pause(1.5)
        capture(app, "window-1-wide-searched")
        resize(app, to: 0.62)
        capture(app, "window-2-narrower")
        resize(app, to: 0.3)
        capture(app, "window-3-narrow")
        log("the search field says '\(search.exists ? search.value as? String ?? "" : "missing")'")
        // The keyboard's place while the window changes.
        if search.exists, search.isHittable { search.tap(); pause(1); capture(app, "window-3-narrow-typing"); app.typeText("w\n"); pause(1.5) }
        resize(app, to: 0.995, 0.995)
        capture(app, "window-4-wide-again")
        log("the search field says '\(search.exists ? search.value as? String ?? "" : "missing")'")
        app.terminate()
        app.launch()
        _ = cover.waitForExistence(timeout: 60)
        pause(3)
        resize(app, to: 0.3)
        pause(3)
        capture(app, "window-5-library")
        for (index, name) in [(0, "first"), (1, "second")] {
            let albums = covers(app, 2)
            guard albums.count > index else { break }
            albums[index].press(forDuration: 1.2); pause(1.5)
            if tap(["Delete from Library"], in: app, wait: 4) {
                capture(app, "window-6-question-\(name)")
                dismissQuestion(app)
            }
        }
        for _ in 0..<8 { app.swipeUp(velocity: .fast) }
        pause(3)
        if let last = covers(app).last {
            last.press(forDuration: 1.2); pause(1.5)
            if tap(["Delete from Library"], in: app, wait: 4) {
                capture(app, "window-6-question-last")
                dismissQuestion(app)
            }
        }
        for _ in 0..<8 { app.swipeDown(velocity: .fast) }
        pause(1)
        // Select in the narrow window.
        if tap(["More"], in: app), tap(["Select"], in: app) {
            for album in covers(app, 2) { album.tap(); pause(0.7) }
            capture(app, "window-7-selecting")
            if tap(["Delete"], in: app) {
                capture(app, "window-8-question")
                dismissQuestion(app)
            }
        }
        resize(app, to: 0.995, 0.995)
        capture(app, "window-9-selecting-wide")
        app.terminate()
    }
}
