import XCTest

/// Saves an album through iOS's share sheet and photographs Albums' share extension until it closes. LAB_LINK is the link to share, and LAB_SHARE names the pictures.
final class ShareTests: LabCase {
    @MainActor
    func testShare() {
        let name = "share-" + (environment["LAB_SHARE"] ?? "")
        let app = XCUIApplication()
        app.launchArguments = ["-link", environment["LAB_LINK"] ?? "https://music.apple.com/us/album/1440881047"]
        app.launch()
        turn(side)
        app.buttons["Open Share Sheet"].firstMatch.tap()
        pause(4)
        let label = NSPredicate(format: "label == 'Albums'")
        let target = { [app.cells.matching(label).firstMatch, app.buttons.matching(label).firstMatch].first { $0.exists && $0.isHittable } }
        for attempt in 1...8 where target() == nil {
            // The row of apps moves sideways, and a list of them up. At the largest text sizes the row shows one app and a half.
            let row = app.cells.matching(identifier: "shareCell").allElementsBoundByIndex.first { $0.isHittable }
            if attempt <= 6, let row {
                let y = row.frame.midY / app.frame.height
                app.coordinate(withNormalizedOffset: CGVector(dx: 0.85, dy: y)).press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.2, dy: y)), withVelocity: .slow, thenHoldForDuration: 0.2)
            } else {
                app.swipeUp(velocity: .slow)
            }
            pause(1)
        }
        guard let albums = target() else { log("no Albums in the share sheet"); capture(app, "\(name)-no-albums"); return }
        log("tapping Albums at \(albums.frame)")
        albums.tap()
        var last = Data(), treed = false
        let start = Date.now
        while Date.now.timeIntervalSince(start) < 15 {
            let picture = XCUIScreen.main.screenshot().pngRepresentation
            if picture != last {
                last = picture
                let at = String(format: "%05.2f", Date.now.timeIntervalSince(start))
                try? picture.write(to: out.appending(path: "\(name)-at-\(at)\(suffix).png"))
                log("\(name): a new picture at \(at)")
            }
            if !treed, app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH 'Added to' OR label BEGINSWITH 'Already in'")).firstMatch.exists {
                treed = true
                log("\(name): the result shows at \(String(format: "%05.2f", Date.now.timeIntervalSince(start)))")
                capture(app, "\(name)-result")
            }
        }
        capture(app, "\(name)-after-15-seconds")
        let close = app.buttons["Close"].firstMatch
        if close.exists, close.isHittable { close.tap(); pause(1.5); capture(app, "\(name)-closed") } else { log("\(name): no Close, so the sheet closed by itself") }
        app.terminate()
    }
}
