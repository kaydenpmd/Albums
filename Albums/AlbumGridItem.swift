import SwiftUI
import UIKit

/// One album in the grid: tap it to open the album in Apple Music, long-press
/// it for Music's menu.
///
/// The menu is UIKit's context menu rather than SwiftUI's `.contextMenu`,
/// because only UIKit can act on a tap on the card at the top of the menu
/// (`willPerformPreviewActionForMenuWith`). Music's card opens the album; so
/// does this one. SwiftUI shows the same card but gives a tap on it nothing to
/// do (Apple Developer Forums thread 766604). The cell itself is still SwiftUI,
/// hosted inside the menu's view.
struct AlbumGridItem: UIViewControllerRepresentable {
    let album: Album
    let coverPixelSize: Int
    /// Whether the album is chosen while the library selects, or nil while it doesn't.
    let isChosen: Bool?
    let choose: () -> Void
    let open: () -> Void
    let delete: () -> Void
    /// The albums that a drag from this one takes, with this one first.
    let dragged: () -> [Album]

    /// What a tap does, and Return on a keyboard.
    var press: () -> Void { isChosen == nil ? open : choose }

    func makeUIViewController(context: Context) -> AlbumGridItemController {
        AlbumGridItemController(item: self)
    }

    func updateUIViewController(_ controller: AlbumGridItemController, context: Context) {
        controller.item = self
    }

    /// The grid proposes a column width; the cell is as tall as it needs at that width.
    func sizeThatFits(_ proposal: ProposedViewSize, uiViewController controller: AlbumGridItemController, context: Context) -> CGSize? {
        guard let width = proposal.width, width.isFinite, width > 0 else { return nil }
        return controller.fittingSize(width: width)
    }
}

final class AlbumGridItemController: UIViewController, UIContextMenuInteractionDelegate {
    var item: AlbumGridItem {
        didSet { host.rootView = cell }
    }

    private lazy var host: UIHostingController<AlbumGridButton> = {
        let host = UIHostingController(rootView: self.cell)
        // The cell is laid out by the SwiftUI grid around it, so it mustn't
        // pad itself for the safe area as a screen-sized view would.
        host.safeAreaRegions = []
        host.view.backgroundColor = .clear
        return host
    }()

    init(item: AlbumGridItem) {
        self.item = item
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not used")
    }

    private var cell: AlbumGridButton {
        AlbumGridButton(
            album: item.album,
            coverPixelSize: item.coverPixelSize,
            isChosen: item.isChosen,
            press: item.press,
            share: { [weak self] in self?.share() },
            delete: item.delete
        )
    }

    override func loadView() {
        view = AlbumGridItemView()
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .clear
        // One group, so that the arrow keys go through all of it and Tab goes past it.
        view.focusGroupIdentifier = "albums"

        addChild(host)
        host.view.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(host.view)
        NSLayoutConstraint.activate([
            host.view.topAnchor.constraint(equalTo: view.topAnchor),
            host.view.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            host.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            host.view.trailingAnchor.constraint(equalTo: view.trailingAnchor),
        ])
        host.didMove(toParent: self)

        view.addInteraction(UIContextMenuInteraction(delegate: self))
        if AlbumDrop.isOn {
            view.addInteraction(UIDragInteraction(delegate: self))
        }
    }

    /// The ring that shows where the keyboard is. It's Music's: around the
    /// cover, with the cover's own corners
    /// (`VerticalLockupCollectionViewCell.layoutSubviews` in iOS 26.1).
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        view.focusEffect = UIFocusHaloEffect(roundedRect: cover, cornerRadius: 7, curve: .continuous)
    }

    override func didUpdateFocus(in context: UIFocusUpdateContext, with coordinator: UIFocusAnimationCoordinator) {
        super.didUpdateFocus(in: context, with: coordinator)
        if context.nextFocusedView === view {
            LogFile.write("[screen] the keyboard is on \(item.album.logName)")
        }
    }

    /// Return does what a tap does. The keys go to the first responder, which
    /// the album is while the keyboard is on it.
    override func pressesBegan(_ presses: Set<UIPress>, with event: UIPressesEvent?) {
        guard presses.contains(where: { $0.key?.keyCode == .keyboardReturnOrEnter || $0.key?.keyCode == .keypadEnter }) else {
            super.pressesBegan(presses, with: event)
            return
        }
        LogFile.write("[screen] Return pressed on \(item.album.logName)")
        item.press()
    }

    /// The cover is a square at the top, as wide as the cell.
    private var cover: CGRect {
        CGRect(x: 0, y: 0, width: view.bounds.width, height: view.bounds.width)
    }

    func fittingSize(width: CGFloat) -> CGSize {
        let height = host.sizeThatFits(in: CGSize(width: width, height: .greatestFiniteMagnitude)).height
        return CGSize(width: width, height: height)
    }

    // MARK: - Long-press menu

    func contextMenuInteraction(
        _ interaction: UIContextMenuInteraction,
        configurationForMenuAtLocation location: CGPoint
    ) -> UIContextMenuConfiguration? {
        let item = item
        // The rest is the menu's. At the third accessibility text size its
        // three items take about five eighths of an iPhone SE's screen.
        let height = (view.window?.bounds.height ?? .infinity) * 3 / 8
        return UIContextMenuConfiguration(
            identifier: item.album.id as NSString,
            previewProvider: { Self.makePreview(for: item, maxHeight: height) },
            actionProvider: { [weak self] _ in self?.makeMenu() }
        )
    }

    /// A tap on the card opens the album in Apple Music, as Music's own card
    /// opens the album's page. The card zooms toward the screen and Music opens
    /// with it. The open starts with the animation, not after it, the way
    /// WebKit opens a tapped link preview (WKContentViewInteraction.mm).
    /// Waiting for the card to animate back into the grid first adds a pause that
    /// Music doesn't have.
    func contextMenuInteraction(
        _ interaction: UIContextMenuInteraction,
        willPerformPreviewActionForMenuWith configuration: UIContextMenuConfiguration,
        animator: any UIContextMenuInteractionCommitAnimating
    ) {
        LogFile.write("[screen] menu card pressed for \(item.album.logName)")
        animator.preferredCommitStyle = .pop
        animator.addAnimations(item.open)
    }

    func contextMenuInteraction(
        _ interaction: UIContextMenuInteraction,
        willDisplayMenuFor configuration: UIContextMenuConfiguration,
        animator: (any UIContextMenuInteractionAnimating)?
    ) {
        LogFile.write("[screen] menu opened for \(item.album.logName)")
    }

    func contextMenuInteraction(
        _ interaction: UIContextMenuInteraction,
        willEndFor configuration: UIContextMenuConfiguration,
        animator: (any UIContextMenuInteractionAnimating)?
    ) {
        LogFile.write("[screen] menu closed")
    }

    private static func makePreview(for item: AlbumGridItem, maxHeight: CGFloat) -> UIViewController {
        let preview = UIHostingController(rootView: AlbumMenuPreview(album: item.album, coverPixelSize: item.coverPixelSize))
        preview.safeAreaRegions = []
        preview.view.backgroundColor = .secondarySystemGroupedBackground
        preview.preferredContentSize = preview.sizeThatFits(
            in: CGSize(width: AlbumMenuPreview.width, height: maxHeight)
        )
        // Whole points, because the view can come out a fraction of a point
        // smaller than asked, and the card then takes the next smaller text.
        preview.preferredContentSize.height.round(.up)
        return preview
    }

    /// Music's layout with Albums' own actions: a row with the icon over the
    /// label, then Delete from Library on its own. Only what manages the
    /// library (the owner's decision, 1 Nov 2026); playing is Music's job. Music's
    /// row uses filled symbols where its list rows use outlines.
    private func makeMenu() -> UIMenu {
        let item = item
        let album = item.album

        let copyLink = UIAction(title: "Copy Link", image: UIImage(systemName: "link.circle.fill")) { _ in
            UIPasteboard.general.url = album.url
            LogFile.write("[screen] Copy Link chosen for \(album.logName)")
        }
        let share = UIAction(title: "Share", image: UIImage(systemName: "square.and.arrow.up.fill")) { [weak self] _ in
            self?.share()
        }
        let delete = UIAction(
            title: "Delete from Library",
            image: UIImage(systemName: "trash"),
            attributes: .destructive
        ) { _ in
            item.delete()
        }

        return UIMenu(children: [
            UIMenu(options: .displayInline, preferredElementSize: .medium, children: [copyLink, share]),
            UIMenu(options: .displayInline, children: [delete]),
        ])
    }

    private func share() {
        let sheet = UIActivityViewController(activityItems: [item.album.url], applicationActivities: nil)
        // iPad shows it as a popover pointing at the album.
        sheet.popoverPresentationController?.sourceView = view
        sheet.popoverPresentationController?.sourceRect = view.bounds
        sheet.completionWithItemsHandler = { activity, completed, _, error in
            let outcome: LogMessage = error.map { "\($0)" } ?? (completed ? "completed" : "not completed")
            LogFile.write("[screen] share sheet closed with \(activity?.rawValue ?? "nothing chosen"), \(outcome)")
        }
        present(sheet, animated: true)
        LogFile.write("[screen] share sheet opened for \(item.album.logName)")
    }
}

// MARK: - Dragging out

/// A drag takes an album to another app as its link, as a drag from Music
/// does (`public.url`, iOS 26.1), under a picture of the cover alone. From a
/// chosen album it takes every chosen one, as in Photos.
extension AlbumGridItemController: UIDragInteractionDelegate {
    func dragInteraction(_ interaction: UIDragInteraction, itemsForBeginning session: any UIDragSession) -> [UIDragItem] {
        let dragItems = item.dragged().map(dragItem)
        // iOS asks for every album's picture before it shows the first one, and
        // its stack shows four at most, with the number of all of them. The four
        // are measured on iPadOS 27.2, which has no name for them.
        for hidden in dragItems.dropFirst(4) { hidden.previewProvider = { nil } }
        return dragItems
    }

    /// The items are asked for at every touch and hold. This comes once the finger moves.
    func dragInteraction(_ interaction: UIDragInteraction, sessionWillBegin session: any UIDragSession) {
        LogFile.write("[screen] drag started with \(session.items.count) album(s) from \(item.album.logName)")
    }

    /// A tap on another album while a finger holds the drag adds that one.
    func dragInteraction(
        _ interaction: UIDragInteraction,
        itemsForAddingTo session: any UIDragSession,
        withTouchAt point: CGPoint
    ) -> [UIDragItem] {
        let taken = session.items.compactMap { $0.localObject as? Album.ID }
        let albums = item.dragged().filter { !taken.contains($0.id) }
        LogFile.write("[screen] \(albums.count) album(s) added to the drag")
        return albums.map(dragItem)
    }

    /// The other albums' covers may not be on the screen, so only this one lifts.
    func dragInteraction(
        _ interaction: UIDragInteraction,
        previewForLifting dragItem: UIDragItem,
        session: any UIDragSession
    ) -> UITargetedDragPreview? {
        guard dragItem.localObject as? Album.ID == item.album.id else { return nil }
        return UITargetedDragPreview(view: host.view, parameters: coverParameters)
    }

    func dragInteraction(_ interaction: UIDragInteraction, session: any UIDragSession, didEndWith operation: UIDropOperation) {
        LogFile.write("[screen] drag ended, \(operation == .copy ? "dropped" : "not dropped", privacy: .public)")
    }

    private func dragItem(for album: Album) -> UIDragItem {
        let provider = NSItemProvider(object: album.url as NSURL)
        provider.registerDataRepresentation(for: .draggedAlbum, visibility: .ownProcess) { completion in
            completion(Data(), nil)
            return nil
        }
        let dragItem = UIDragItem(itemProvider: provider)
        dragItem.localObject = album.id
        dragItem.previewProvider = { [weak self] in self?.dragPreview(of: album) }
        return dragItem
    }

    /// What iOS shows once it draws the drag itself, about a second after it
    /// began. The album under the finger needs a picture here too, or it
    /// disappears when iOS stacks the others on it.
    private func dragPreview(of album: Album) -> UIDragPreview? {
        guard album.id != item.album.id else {
            return UIDragPreview(view: host.view, parameters: coverParameters)
        }
        guard let image = ArtworkLoader.shared.savedImage(for: album, pixelSize: item.coverPixelSize) else { return nil }
        let picture = UIImageView(image: image)
        picture.contentMode = .scaleAspectFit
        picture.frame = cover
        return UIDragPreview(view: picture, parameters: coverParameters)
    }

    private var coverParameters: UIDragPreviewParameters {
        let parameters = UIDragPreviewParameters()
        parameters.backgroundColor = .clear
        parameters.visiblePath = UIBezierPath(roundedRect: cover, cornerRadius: 7)
        return parameters
    }
}

/// The view behind one album, which an iPad's keyboard can reach. Tab goes to
/// the grid, and the arrow keys go from album to album.
private final class AlbumGridItemView: UIView {
    override var canBecomeFocused: Bool { true }
    /// So that UIKit makes the album the first responder while the keyboard is on it.
    override var canBecomeFirstResponder: Bool { true }
}

/// The cell itself: tapping it opens the album in Apple Music, or chooses it
/// while the library selects. Its accessibility actions repeat the long-press
/// menu for VoiceOver.
struct AlbumGridButton: View {
    let album: Album
    let coverPixelSize: Int
    let isChosen: Bool?
    let press: () -> Void
    let share: () -> Void
    let delete: () -> Void
    /// Whether the cell shows the album's cover, which only the listing's pictures track (DemoLibrary.isOn).
    @State private var showsCover = false

    var body: some View {
        Button(action: press) {
            AlbumGridCell(
                album: album,
                coverPixelSize: coverPixelSize,
                isChosen: isChosen,
                coverShown: DemoLibrary.isOn ? { showsCover = $0 } : nil
            )
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isChosen == true ? .isSelected : [])
        .accessibilityHint(isChosen == nil ? "Opens in Apple Music" : "")
        .accessibilityIdentifier(identifier)
        .accessibilityAction(named: Text("Copy Link")) {
            UIPasteboard.general.url = album.url
            LogFile.write("[screen] Copy Link by VoiceOver for \(album.logName)")
        }
        .accessibilityAction(named: Text("Share"), share)
        .accessibilityAction(named: Text("Delete from Library"), delete)
    }

    /// "album waiting" while the album waits for its details, then "album", and "album with cover" once its cover shows in the listing's pictures. Their UI test waits for every cover on screen before it takes a picture (pictures/ListingUITests/ListingTests.swift). VoiceOver doesn't read an identifier.
    private var identifier: String {
        if showsCover {
            "album with cover"
        } else if album.isPending {
            "album waiting"
        } else {
            "album"
        }
    }
}
