import XCTest

/// Settings that the other tests need.
final class SetupTests: LabCase {
    /// On an iPad, Full Screen Apps in Settings' Multitasking & Gestures, so an app fills the screen without the grip in its corner. From pictures/ListingUITests/ListingTests.swift.
    @MainActor
    func testFullScreenApps() {
        let settings = XCUIApplication(bundleIdentifier: "com.apple.Preferences")
        settings.launch()
        let labeled = { (label: String) in settings.descendants(matching: .any).matching(NSPredicate(format: "label == %@", label)).firstMatch }
        let row = labeled("Multitasking & Gestures")
        let sidebar = [settings.collectionViews.firstMatch, settings.tables.firstMatch].first(where: \.exists) ?? settings
        var swipes = 0
        while !(row.exists && row.isHittable) && swipes < 6 { sidebar.swipeUp(); swipes += 1 }
        guard row.exists && row.isHittable else { XCTFail("no Multitasking & Gestures"); return }
        row.tap()
        let fullScreen = labeled("Full Screen Apps")
        guard fullScreen.waitForExistence(timeout: 5) else { XCTFail("no Full Screen Apps"); return }
        fullScreen.tap()
        pause(1)
        log("chose Full Screen Apps")
        settings.terminate()
    }
}
