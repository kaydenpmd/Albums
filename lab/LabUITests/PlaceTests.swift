import XCTest

/// Which albums are on the screen before and after a turn, for each way of keeping the place in the lab's own app.
final class PlaceTests: LabCase {
    @MainActor
    private func shown(_ app: XCUIApplication) -> String {
        let all = elements(app)
        guard let page = all.first(where: { $0.elementType == .window })?.frame else { return "nothing" }
        let titles = all.filter { $0.elementType == .staticText && $0.label.hasPrefix("Album ") && $0.frame.intersects(page) }
        return "\(Int(page.width))x\(Int(page.height)): " + titles.map { "\($0.label.dropFirst(6)) \(Int($0.frame.minY.rounded()))" }.joined(separator: ", ")
    }

    /// LAB_LINK names the ways, with a space between them.
    @MainActor
    func testWays() {
        let turns: [(Int, UIDeviceOrientation)] = [(1, .portrait), (2, .landscapeLeft), (3, .portrait), (4, .landscapeRight), (5, .landscapeLeft), (6, .portrait)]
        let app = XCUIApplication(bundleIdentifier: "com.local.albumslabhost")
        for way in (environment["LAB_LINK"] ?? "").split(separator: " ").map(String.init) {
            for (name, times) in [("top", 0), ("little", 1), ("middle", 3), ("end", 14)] {
                turn(.portrait)
                app.launchArguments = ["-place", way]
                app.launch(); pause(1.5)
                if times > 0 { scroll(app, by: 0.6, times: times) }
                for (step, to) in turns {
                    if step > 1 { turn(to) }
                    log("\(way) \(name) \(step) \(shown(app))")
                    if name == "middle" { shot("place-\(way)-\(step)") }
                }
                guard name == "middle" else { continue }
                app.windows.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.2, dy: 0.012)).tap(); pause(1.5)
                log("\(way) after a tap on the status bar \(shown(app))")
            }
            app.terminate()
        }
    }
}
