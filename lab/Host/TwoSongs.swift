import SwiftUI
import UIKit

// LAB (albums-lab, Dec 30, 2026): never merged. One drag with two songs of the same album, as from an album's page in Music. SwiftUI's onDrag gives one item alone.
struct TwoSongs: UIViewRepresentable {
    static let links = ["https://music.apple.com/us/album/1440881047?i=1440881162", "https://music.apple.com/us/album/1440881047?i=1440881357"]

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> UILabel {
        let label = UILabel()
        label.text = "Two songs"; label.accessibilityIdentifier = "Two songs"; label.textAlignment = .center
        label.textColor = .white; label.backgroundColor = UIColor.gray.withAlphaComponent(0.4); label.isUserInteractionEnabled = true
        let drag = UIDragInteraction(delegate: context.coordinator); drag.isEnabled = true; label.addInteraction(drag)
        return label
    }

    func updateUIView(_ label: UILabel, context: Context) {}

    final class Coordinator: NSObject, UIDragInteractionDelegate {
        func dragInteraction(_ interaction: UIDragInteraction, itemsForBeginning session: any UIDragSession) -> [UIDragItem] {
            TwoSongs.links.map { UIDragItem(itemProvider: NSItemProvider(object: NSURL(string: $0)!)) }
        }
    }
}
