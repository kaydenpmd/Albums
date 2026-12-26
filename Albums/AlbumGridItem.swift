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
            choose: item.choose,
            open: item.open,
            share: { [weak self] in self?.share() },
            delete: item.delete
        )
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .clear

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

/// The cell itself: tapping it opens the album in Apple Music, or chooses it
/// while the library selects. Its accessibility actions repeat the long-press
/// menu for VoiceOver.
struct AlbumGridButton: View {
    let album: Album
    let coverPixelSize: Int
    let isChosen: Bool?
    let choose: () -> Void
    let open: () -> Void
    let share: () -> Void
    let delete: () -> Void
    /// Whether the cell shows the album's cover, which only the listing's pictures track (DemoLibrary.isOn).
    @State private var showsCover = false

    var body: some View {
        Button(action: isChosen == nil ? open : choose) {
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
