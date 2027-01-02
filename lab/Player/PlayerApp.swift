import AVFoundation
import MediaPlayer
import SwiftUI
import UIKit

// LAB (albums-lab, Jan 1, 2027): never merged. It plays silence under a song's name, so that iOS shows its own Now Playing card on the Lock Screen. With -class it draws that card from iOS's own class instead.
@main
struct PlayerApp: App {
    var body: some Scene {
        WindowGroup {
            if ProcessInfo.processInfo.arguments.contains("-class") { AppleCard().ignoresSafeArea() } else { Playing() }
        }
    }
}

struct Playing: View {
    @State private var state = "starting"
    var body: some View {
        Text(state).font(.caption).accessibilityIdentifier("state").task { state = Player.shared.start() }
    }
}

final class Player {
    nonisolated(unsafe) static let shared = Player()
    private var audio: AVAudioPlayer?
    static let environment = ProcessInfo.processInfo.environment
    static let title = environment["LAB_TITLE"] ?? "Don't Chart"
    static let artist = environment["LAB_ARTIST"] ?? "Cardi B"
    static let cover = environment["LAB_COVER"].flatMap { UIImage(contentsOfFile: $0) } ?? drawn()

    func start() -> String {
        var said: [String] = []
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .default)
            try session.setActive(true)
            said.append("route \(session.currentRoute.outputs.map(\.portType.rawValue))")
            let audio = try AVAudioPlayer(data: Self.silence())
            audio.numberOfLoops = -1
            said.append("plays \(audio.play())")
            self.audio = audio
        } catch { said.append("error \(error)") }
        let commands = MPRemoteCommandCenter.shared()
        for command in [commands.playCommand, commands.pauseCommand, commands.togglePlayPauseCommand, commands.nextTrackCommand, commands.previousTrackCommand] {
            command.addTarget { _ in .success }
        }
        MPNowPlayingInfoCenter.default().nowPlayingInfo = [
            MPMediaItemPropertyTitle: Self.title,
            MPMediaItemPropertyArtist: Self.artist,
            MPMediaItemPropertyAlbumTitle: "Album",
            MPMediaItemPropertyPlaybackDuration: 164.0,
            MPNowPlayingInfoPropertyElapsedPlaybackTime: 40.0,
            MPNowPlayingInfoPropertyPlaybackRate: 1.0,
            MPMediaItemPropertyArtwork: Self.artwork(),
        ]
        MPNowPlayingInfoCenter.default().playbackState = .playing
        said.append("cover \(Self.cover.size)")
        return said.joined(separator: ", ")
    }

    // iOS asks for the picture on a thread of its own.
    private static func artwork() -> MPMediaItemArtwork {
        let image = cover
        return MPMediaItemArtwork(boundsSize: image.size) { @Sendable _ in image }
    }

    /// Two seconds of silence as a WAV file.
    private static func silence() -> Data {
        let rate: UInt32 = 44100, bytes = rate * 2 * 2
        var data = Data()
        func text(_ s: String) { data.append(contentsOf: Array(s.utf8)) }
        func number<T: FixedWidthInteger>(_ n: T) { withUnsafeBytes(of: n.littleEndian) { data.append(contentsOf: $0) } }
        text("RIFF"); number(36 + bytes); text("WAVEfmt "); number(UInt32(16)); number(UInt16(1)); number(UInt16(1))
        number(rate); number(rate * 2); number(UInt16(2)); number(UInt16(16)); text("data"); number(bytes)
        data.append(Data(count: Int(bytes)))
        return data
    }

    private static func drawn() -> UIImage {
        UIGraphicsImageRenderer(size: CGSize(width: 600, height: 600)).image { context in
            UIColor.systemOrange.setFill(); context.fill(CGRect(x: 0, y: 0, width: 600, height: 600))
            UIColor.systemPurple.setFill(); context.fill(CGRect(x: 0, y: 300, width: 600, height: 300))
        }
    }
}

/// iOS's own card, MRULockscreenView from MediaControls.framework, as the Lock Screen has it, with what it does at this text size written into card.txt.
struct AppleCard: UIViewControllerRepresentable {
    func makeUIViewController(context: Context) -> CardController { CardController() }
    func updateUIViewController(_ controller: CardController, context: Context) {}
}

final class CardController: UIViewController {
    private var lines: [String] = []

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        say("text size \(traitCollection.preferredContentSizeCategory.rawValue), screen \(view.bounds.size)")
        let handle = dlopen("/System/Library/PrivateFrameworks/MediaControls.framework/MediaControls", RTLD_NOW)
        say("MediaControls \(handle == nil ? "isn't here: \(String(cString: dlerror()))" : "is here")")
        for name in ["mru_expandedTitleFont", "mru_expandedSubtitleFont", "mru_titleFont", "mru_subtitleFont", "mru_controlCenterTitleFont"] {
            let selector = NSSelectorFromString(name)
            let font = UIFont.responds(to: selector) ? UIFont.perform(selector)?.takeUnretainedValue() as? UIFont : nil
            say("\(name) \(font.map { "\($0.pointSize) pt, \($0.fontName)" } ?? "none")")
        }
        draw()
        try? lines.joined(separator: "\n").write(to: URL.documentsDirectory.appending(path: "card.txt"), atomically: true, encoding: .utf8)
    }

    private func draw() {
        guard let type = NSClassFromString("MRULockscreenView") as? UIView.Type else { return say("no MRULockscreenView") }
        let card = type.init(frame: CGRect(x: 8, y: 100, width: view.bounds.width - 16, height: 200))
        card.backgroundColor = UIColor(white: 0.14, alpha: 1)
        call(card, "setShowArtworkView:", true)
        setInsets(card, UIEdgeInsets(top: 14, left: 14, bottom: 14, right: 14))
        view.addSubview(card)
        if let header = child(card, "headerView"), let label = child(header, "labelView") {
            set(label, "setTitle:", Player.title); set(label, "setSubtitle:", Player.artist)
            call(label, "setShowSubtitle:", true)
        } else { say("no labels in the card") }
        card.layoutIfNeeded()
        let fit = card.sizeThatFits(CGSize(width: card.bounds.width, height: .greatestFiniteMagnitude))
        say("the card wants \(fit)")
        card.frame.size.height = fit.height.isFinite && fit.height > 0 && fit.height < 2000 ? fit.height : 200
        card.setNeedsLayout(); card.layoutIfNeeded()
        tell(card, 0)
    }

    private func child(_ of: UIView, _ name: String) -> UIView? {
        of.responds(to: NSSelectorFromString(name)) ? of.perform(NSSelectorFromString(name))?.takeUnretainedValue() as? UIView : nil
    }
    private func set(_ on: UIView, _ name: String, _ value: String) {
        if on.responds(to: NSSelectorFromString(name)) { on.perform(NSSelectorFromString(name), with: value) } else { say("no \(name)") }
    }
    private func call(_ on: UIView, _ name: String, _ value: Bool) {
        let selector = NSSelectorFromString(name)
        guard on.responds(to: selector), let method = class_getInstanceMethod(type(of: on), selector) else { return say("no \(name)") }
        typealias Setter = @convention(c) (AnyObject, Selector, Bool) -> Void
        unsafeBitCast(method_getImplementation(method), to: Setter.self)(on, selector, value)
    }
    private func setInsets(_ on: UIView, _ insets: UIEdgeInsets) {
        let selector = NSSelectorFromString("setContentEdgeInsets:")
        guard on.responds(to: selector), let method = class_getInstanceMethod(type(of: on), selector) else { return say("no setContentEdgeInsets:") }
        typealias Setter = @convention(c) (AnyObject, Selector, UIEdgeInsets) -> Void
        unsafeBitCast(method_getImplementation(method), to: Setter.self)(on, selector, insets)
    }
    private func tell(_ view: UIView, _ depth: Int) {
        let place = view.convert(view.bounds, to: self.view)
        var line = String(repeating: "  ", count: depth) + "\(type(of: view)) x \(place.minX) y \(place.minY) w \(place.width) h \(place.height)"
        if view.isHidden { line += " hidden" }
        if view.alpha < 1 { line += " alpha \(view.alpha)" }
        if view.layer.cornerRadius > 0 { line += " corner \(view.layer.cornerRadius)" }
        if let label = view as? UILabel { line += " '\(label.text ?? "")' \(label.font.pointSize) pt \(label.font.fontName)" }
        say(line)
        if depth < 9 { view.subviews.forEach { tell($0, depth + 1) } }
    }
    private func say(_ line: String) { lines.append(line) }
}
