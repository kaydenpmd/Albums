import SwiftUI

/// The card above the long-press menu, like Music's: the cover, then the title
/// over the artist, and a ">" because tapping the card opens the album (see
/// `AlbumGridItem`). Measured from the owner's iOS 27.2 screenshot on a 375 pt
/// iPhone: a 300 pt card; a 92 pt cover inset 16 pt, its 16 pt corners
/// concentric with the card's 32 pt ones; a 16 pt gap to the text; a 17 pt
/// semibold title over a 15 pt artist; a regular-weight chevron 12 pt from the
/// edge. The 2 pt between the title and the artist and the 8 pt minimum
/// before the chevron are estimates. Nobody measured them, and no system
/// value exists for them.
struct AlbumMenuPreview: View {
    static let width: CGFloat = 300

    let album: Album

    var body: some View {
        // No stack spacing, because it would also go either side of the Spacer and
        // squeeze the title onto two lines. The gaps are padding instead.
        HStack(spacing: 0) {
            // This is the grid's size, already in memory, so the card appears
            // with its cover rather than a placeholder.
            ArtworkView(album: album, pixelSize: AlbumGridCell.artworkPixelSize, cornerRadius: 16)
                .frame(width: 92, height: 92)
                .padding(.trailing, 16)

            VStack(alignment: .leading, spacing: 2) {
                album.titleWithBadge
                    .font(.headline)
                    .lineLimit(2)
                    // The E at the title's cap height, as Apple's is, and as
                    // the grid's is.
                    .imageScale(.small)

                Text(album.displayArtist)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Spacer(minLength: 8)

            Image(systemName: "chevron.forward")
                .font(.body)
                .foregroundStyle(.tertiary)
                .accessibilityHidden(true)
        }
        .padding(.vertical, 16)
        .padding(.leading, 16)
        .padding(.trailing, 12)
        .frame(width: Self.width)
        .background(Color(.secondarySystemGroupedBackground))
        // VoiceOver reads the card in one piece, as it reads the album in the
        // grid. It read the ">" as "Forward" (iOS 27.2).
        .accessibilityElement(children: .combine)
    }
}

extension Album {
    /// The title, with the explicit "E" after it when there is one, flowing
    /// with the text if the title wraps. The E is gray, as Music's is. Until
    /// Dec 23, 2026, it was at the symbol's medium scale, 15.5 pt beside
    /// capitals 12 pt tall on the SE (Albums' look audit, run 51218463824).
    var titleWithBadge: Text {
        guard isExplicit else { return Text(displayTitle) }
        let badge = Text(Image(systemName: "e.square.fill"))
            .foregroundStyle(.secondary)
            .accessibilityLabel("Explicit")
        return Text("\(displayTitle) \(badge)")
    }
}

extension View {
    /// Asks before deleting, as Apple Music does. `album` is the one waiting
    /// for an answer; setting it presents the question.
    func confirmDeletion(of album: Binding<Album?>, in store: AlbumStore) -> some View {
        modifier(ConfirmDeletion(album: album, store: store))
    }
}

private struct ConfirmDeletion: ViewModifier {
    @Binding var album: Album?
    let store: AlbumStore

    func body(content: Content) -> some View {
        content.confirmationDialog(
            "Delete this album from your library?",
            isPresented: Binding(get: { album != nil }, set: { if !$0 { album = nil } }),
            titleVisibility: .visible,
            presenting: album
        ) { album in
            Button("Delete Album", role: .destructive) {
                LogFile.write("[screen] Delete Album pressed for \(album.logName)")
                // A delete that can't be written leaves the album in the grid.
                // LibraryFile logs why.
                try? withAnimation { try store.delete(album) }
            }
        } message: { album in
            Text("\u{201C}\(album.displayTitle)\u{201D} stays in Apple Music.")
        }
    }
}
