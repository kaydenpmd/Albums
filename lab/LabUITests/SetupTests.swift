import XCTest

/// Settings that the other tests need.
final class SetupTests: LabCase {
    /// On an iPad, Full Screen Apps in Settings' Multitasking & Gestures, so an app fills the screen without the grip in its corner. From pictures/ListingUITests/ListingTests.swift.
    @MainActor
    func testFullScreenApps() { choose("Full Screen Apps") }

    /// The other choice there, which an iPad starts with.
    @MainActor
    func testWindowedApps() { choose("Windowed Apps") }

    @MainActor
    private func choose(_ name: String) {
        let settings = XCUIApplication(bundleIdentifier: "com.apple.Preferences")
        settings.launch()
        let labeled = { (label: String) in settings.descendants(matching: .any).matching(NSPredicate(format: "label == %@", label)).firstMatch }
        let row = labeled("Multitasking & Gestures")
        let sidebar = [settings.collectionViews.firstMatch, settings.tables.firstMatch].first(where: \.exists) ?? settings
        var swipes = 0
        while !(row.exists && row.isHittable) && swipes < 6 { sidebar.swipeUp(); swipes += 1 }
        guard row.exists && row.isHittable else { XCTFail("no Multitasking & Gestures"); return }
        row.tap()
        let choice = labeled(name)
        guard choice.waitForExistence(timeout: 5) else { XCTFail("no \(name)"); return }
        choice.tap()
        pause(1)
        log("chose \(name)")
        settings.terminate()
    }

    /// Opens Apps in Settings and waits until the list is there. In a new simulator that took more than two minutes, and a test that waits less finds an empty page.
    @MainActor
    func testWarmSettings() {
        let settings = XCUIApplication(bundleIdentifier: "com.apple.Preferences")
        let labeled = { (label: String) in settings.descendants(matching: .any).matching(NSPredicate(format: "label == %@", label)).firstMatch }
        for attempt in 1...3 {
            settings.launch()
            let sidebar = [settings.collectionViews.firstMatch, settings.tables.firstMatch].first(where: \.exists) ?? settings
            let apps = labeled("Apps")
            var swipes = 0
            while !(apps.exists && apps.isHittable) && swipes < 8 { sidebar.swipeUp(); swipes += 1 }
            guard apps.exists, apps.isHittable else { log("no Apps row"); return }
            apps.tap()
            let came = labeled("Calendar").waitForExistence(timeout: 150)
            log("attempt \(attempt): the list of apps came: \(came)")
            settings.terminate()
            if came { return }
        }
    }
}
