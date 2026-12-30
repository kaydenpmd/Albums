import SwiftUI
import UIKit

// LAB (albums-lab, Dec 30, 2026): never merged. With -stack KIND, three covers in a row. A drag from one takes all three, as chosen albums do in Albums. KIND is a way to give the drag its pictures, and a last letter m adds a menu for touch and hold.
struct StackPage: UIViewControllerRepresentable {
    let kind: String
    func makeUIViewController(context: Context) -> StackController { StackController(kind: kind) }
    func updateUIViewController(_ controller: StackController, context: Context) {}
}

final class StackController: UIViewController, UIDragInteractionDelegate, UIContextMenuInteractionDelegate {
    private let kind: String, hasMenu: Bool
    private var covers: [UIImageView] = []
    private let square = CGRect(x: 0, y: 0, width: 180, height: 180)

    init(kind: String) {
        hasMenu = kind.hasSuffix("m")
        self.kind = hasMenu ? String(kind.dropLast()) : kind
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { nil }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black
        let title = UILabel(frame: CGRect(x: 30, y: 50, width: 700, height: 50))
        title.text = kind + (hasMenu ? " with a menu" : ""); title.textColor = .white; title.font = .systemFont(ofSize: 34)
        view.addSubview(title)
        for (index, color) in [UIColor.systemRed, .systemGreen, .systemBlue].enumerated() {
            let cover = UIImageView(image: Self.picture(color, index + 1))
            cover.frame = square.offsetBy(dx: 30 + CGFloat(index) * 210, dy: 120)
            cover.isUserInteractionEnabled = true; cover.isAccessibilityElement = true; cover.accessibilityIdentifier = "cover \(index + 1)"
            if hasMenu { cover.addInteraction(UIContextMenuInteraction(delegate: self)) }
            let drag = UIDragInteraction(delegate: self); drag.isEnabled = true; cover.addInteraction(drag)
            covers.append(cover); view.addSubview(cover)
        }
    }

    private static func picture(_ color: UIColor, _ number: Int) -> UIImage {
        UIGraphicsImageRenderer(size: CGSize(width: 180, height: 180)).image { context in
            color.setFill(); context.fill(CGRect(x: 0, y: 0, width: 180, height: 180))
            ("\(number)" as NSString).draw(at: CGPoint(x: 60, y: 30), withAttributes: [.font: UIFont.boldSystemFont(ofSize: 100), .foregroundColor: UIColor.white])
        }
    }

    private var parameters: UIDragPreviewParameters {
        let parameters = UIDragPreviewParameters()
        parameters.backgroundColor = .clear; parameters.visiblePath = UIBezierPath(roundedRect: square, cornerRadius: 7)
        return parameters
    }

    private func copy(of index: Int) -> UIImageView {
        let copy = UIImageView(image: covers[index].image); copy.frame = square
        return copy
    }

    func dragInteraction(_ interaction: UIDragInteraction, itemsForBeginning session: any UIDragSession) -> [UIDragItem] {
        guard let touched = covers.firstIndex(where: { $0 === interaction.view }) else { return [] }
        // The later ways, Dec 30, 2026, 7 AM: view gives the touched cover itself, viewnil with nothing for the others, touchednil nothing for the touched one, single and singlenil are one cover, and many is 60.
        let others = covers.indices.filter { $0 != touched }, began = ContinuousClock.now
        GridLog.write("\(kind): asked for the items")
        return ([touched] + (kind.hasPrefix("single") ? [] : kind == "many" ? (0..<59).map { others[$0 % 2] } : others)).enumerated().map { place, index in
            let item = UIDragItem(itemProvider: NSItemProvider(object: NSURL(string: "https://example.com/\(index + 1)")!))
            item.localObject = index
            switch kind {
            case "now": if index != touched { item.previewProvider = { UIDragPreview(view: self.copy(of: index), parameters: self.parameters) } }
            case "nil": if index != touched { item.previewProvider = { nil } }
            case "all", "both": item.previewProvider = { UIDragPreview(view: self.copy(of: index), parameters: self.parameters) }
            case "allnil": item.previewProvider = { index == 1 ? nil : UIDragPreview(view: self.copy(of: index), parameters: self.parameters) }
            case "plain": item.previewProvider = { UIDragPreview(view: self.copy(of: index)) }
            case "view", "viewnil", "touchednil", "single", "singlenil", "many":
                item.previewProvider = {
                    GridLog.write("\(self.kind): picture \(place) asked for \(began.duration(to: .now)) after the items")
                    let ofTouched = index == touched
                    if ofTouched ? self.kind.hasSuffix("ednil") || self.kind == "singlenil" : self.kind == "viewnil" { return nil }
                    return UIDragPreview(view: ofTouched ? self.covers[index] : self.copy(of: index), parameters: self.parameters)
                }
            default: break
            }
            return item
        }
    }

    func dragInteraction(_ interaction: UIDragInteraction, previewForLifting item: UIDragItem, session: any UIDragSession) -> UITargetedDragPreview? {
        guard let index = item.localObject as? Int, let touched = interaction.view else { return nil }
        if covers[index] === touched { return UITargetedDragPreview(view: touched, parameters: parameters) }
        guard kind == "targets" || kind == "both" else { return nil }
        return UITargetedDragPreview(view: copy(of: index), parameters: parameters, target: UIDragPreviewTarget(container: view, center: touched.center))
    }

    func contextMenuInteraction(_ interaction: UIContextMenuInteraction, configurationForMenuAtLocation location: CGPoint) -> UIContextMenuConfiguration? {
        UIContextMenuConfiguration(actionProvider: { _ in UIMenu(children: [UIAction(title: "Copy Link") { _ in }]) })
    }
}
