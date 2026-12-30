import GameController
import SwiftUI
import UIKit

// LAB (albums-lab, Dec 29, 2026): never merged. What iOS says about the keyboard and the pointer, in grid.log.

/// Whether iOS counts a keyboard as attached and where its focus is, a line each time that changes.
@MainActor
enum KeyboardState {
    private static var last = ""
    private static var timer: Timer?

    static func start() {
        guard timer == nil else { return }
        timer = Timer.scheduledTimer(withTimeInterval: 0.2, repeats: true) { _ in MainActor.assumeIsolated { check() } }
    }

    private static func check() {
        let key = "_isHardwareKeyboardAvailable"
        let device = UIDevice.current
        let available = device.responds(to: NSSelectorFromString(key)) ? String(describing: device.value(forKey: key) ?? "nil") : "unknown"
        let window = UIApplication.shared.connectedScenes.compactMap { ($0 as? UIWindowScene)?.keyWindow }.first
        let system = window.flatMap { UIFocusSystem.focusSystem(for: $0) }
        let focus = system?.focusedItem.map { String(describing: type(of: $0)).prefix(50).description } ?? "nothing"
        let now = "state: keyboard available \(available), GCKeyboard \(GCKeyboard.coalesced != nil), focus system \(system != nil), focus on \(focus)"
        if now != last { last = now; GridLog.write(now) }
    }
}

/// A black page that logs where the pointer is over it.
struct PointerPage: UIViewRepresentable {
    func makeUIView(context: Context) -> PointerView { PointerView() }
    func updateUIView(_ view: PointerView, context: Context) {}
}

final class PointerView: UIView {
    private let place = UILabel(frame: CGRect(x: 20, y: 60, width: 400, height: 30))

    init() {
        super.init(frame: .zero)
        backgroundColor = .black
        place.textColor = .white
        addSubview(place)
        addGestureRecognizer(UIHoverGestureRecognizer(target: self, action: #selector(moved)))
        GridLog.write("==== pointer")
    }
    required init?(coder: NSCoder) { fatalError() }

    @objc private func moved(_ hover: UIHoverGestureRecognizer) {
        let point = hover.location(in: nil)
        place.text = "\(Int(point.x)) \(Int(point.y))"
        GridLog.write("pointer at \(Int(point.x)) \(Int(point.y)) state \(hover.state.rawValue)")
    }
}
