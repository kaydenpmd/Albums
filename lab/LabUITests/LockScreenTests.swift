import XCTest

/// LAB (Jan 1, 2027): iOS's own Now Playing card on the Lock Screen, at the text size that the script set, to compare Ammy's card with.
final class LockScreenTests: LabCase {
    private let player = XCUIApplication(bundleIdentifier: "com.local.labplayer")

    /// The button at the side. On the simulator a second press lights the screen up again.
    @MainActor
    private func sideButton() {
        let selector = NSSelectorFromString("pressLockButton")
        guard XCUIDevice.shared.responds(to: selector) else { return log("no pressLockButton") }
        XCUIDevice.shared.perform(selector)
    }

    @MainActor
    private func play() {
        player.launchEnvironment = ["LAB_COVER": environment["LAB_COVER"] ?? "", "LAB_TITLE": environment["LAB_TITLE"] ?? "Don't Chart", "LAB_ARTIST": environment["LAB_ARTIST"] ?? "Cardi B"]
        player.launch()
        _ = player.wait(for: .runningForeground, timeout: 30)
        pause(3)
        log("player: \(player.staticTexts["state"].firstMatch.label)")
    }

    @MainActor
    func testLockScreen() {
        play()
        sideButton(); pause(2); shot("off")
        sideButton(); pause(2); shot("lock")
        try? springboard.debugDescription.write(to: out.appending(path: "lock" + suffix + "__tree.txt"), atomically: true, encoding: .utf8)
        for text in springboard.staticTexts.allElementsBoundByIndex where [environment["LAB_TITLE"] ?? "Don't Chart", environment["LAB_ARTIST"] ?? "Cardi B"].contains(where: text.label.contains) {
            log("TEXT '\(text.label)' at \(text.frame)")
        }
        XCUIDevice.shared.press(.home); pause(2); shot("after")
    }

    /// Control Center's card, in case the Lock Screen shows none.
    @MainActor
    func testControlCenter() {
        play()
        let screen = springboard.frame
        let top = springboard.coordinate(withNormalizedOffset: .zero)
        if screen.height < 700 {
            top.withOffset(CGVector(dx: screen.width / 2, dy: screen.height - 2)).press(forDuration: 0.05, thenDragTo: top.withOffset(CGVector(dx: screen.width / 2, dy: screen.height * 0.3)))
        } else {
            top.withOffset(CGVector(dx: screen.width - 30, dy: 2)).press(forDuration: 0.05, thenDragTo: top.withOffset(CGVector(dx: screen.width - 30, dy: screen.height * 0.5)))
        }
        pause(2); shot("controlcenter")
        XCUIDevice.shared.press(.home); pause(1)
    }

    /// The card drawn by iOS's own class in the lab's app.
    @MainActor
    func testClass() {
        player.launchArguments = ["-class"]
        player.launchEnvironment = ["LAB_COVER": environment["LAB_COVER"] ?? ""]
        player.launch()
        pause(3); shot("class")
    }
}
