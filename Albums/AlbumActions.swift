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
///
/// At the accessibility text sizes the title and the artist are under the
/// cover, on as many lines as they need. Beside it they had room for a few
/// letters. The 12 pt over them is an estimate too. Where that makes the card
/// too tall for the menu to stay on screen, its text is the largest that fits.
struct AlbumMenuPreview: View {
    static let width: CGFloat = 300

    let album: Album
    /// The grid's, so the cover is already in memory and the card appears with
    /// it rather than a placeholder.
    let coverPixelSize: Int

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        ViewThatFits(in: .vertical) {
            ForEach(typeSize.andSmaller, id: \.self) { size in
                card.dynamicTypeSize(size)
            }
        }
    }

    private var card: some View {
        let isLarge = typeSize.isAccessibilitySize

        return VStack(alignment: .leading, spacing: 12) {
            // No stack spacing, because it would also go either side of the Spacer and
            // squeeze the title onto two lines. The gaps are padding instead.
            HStack(spacing: 0) {
                ArtworkView(album: album, pixelSize: coverPixelSize, cornerRadius: 16)
                    .frame(width: 92, height: 92)
                    .padding(.trailing, 16)

                if !isLarge { titleAndArtist }

                Spacer(minLength: 8)

                Image(systemName: "chevron.forward")
                    .font(.body)
                    .foregroundStyle(.tertiary)
                    .accessibilityHidden(true)
            }

            if isLarge { titleAndArtist }
        }
        .padding(.vertical, 16)
        .padding(.leading, 16)
        .padding(.trailing, 12)
        .frame(width: Self.width)
        // VoiceOver reads the card in one piece, as it reads the album in the
        // grid. It read the ">" as "Forward" (iOS 27.2).
        .accessibilityElement(children: .combine)
    }

    private var titleAndArtist: some View {
        VStack(alignment: .leading, spacing: 2) {
            album.titleWithBadge
                .font(.headline)
                .lineLimit(typeSize.isAccessibilitySize ? nil : 2)
                // The E at the title's cap height, as Apple's is, and as
                // the grid's is.
                .imageScale(.small)

            Text(album.displayArtist)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .lineLimit(typeSize.isAccessibilitySize ? nil : 1)
        }
    }
}

extension Album {
    /// The title, with the explicit "E" after it when there is one, flowing
    /// with the text if the title wraps. The E is gray, as Music's is. Until
    /// Dec 23, 2026, it was at the symbol's medium scale, 15.5 pt beside
    /// capitals 12 pt tall on the SE (Albums' look audit, run 51218463824).
    var titleWithBadge: Text {
        guard isExplicit else { return Text(displayTitle) }
        let badge = Text(Image(systemName: "e.square.fill")).foregroundStyle(.secondary)
        // VoiceOver doesn't take a label from a symbol inside a text (iOS
        // 27.2), so the label is on the whole title, in the grid's words.
        return Text("\(displayTitle) \(badge)").accessibilityLabel("\(displayTitle), Explicit")
    }
}

extension View {
    /// Asks before deleting `albums`, as Apple Music does before it deletes
    /// one. iOS 27 points the question at the view it's on, as Photos' question
    /// points at its photo, so it goes on the album's own item in the grid or
    /// on the Delete button. `deleted` runs once the albums are gone.
    func confirmDeletion(
        of albums: [Album],
        isPresented: Binding<Bool>,
        in store: AlbumStore,
        deleted: @escaping () -> Void = {}
    ) -> some View {
        let one = albums.count == 1 ? albums.first : nil
        let question = one == nil ? "Delete these \(albums.count) albums from your library?" : "Delete this album from your library?"
        let answer = one == nil ? "Delete \(albums.count) Albums" : "Delete Album"
        return confirmationDialog(question, isPresented: isPresented, titleVisibility: .visible) {
            Button(answer, role: .destructive) {
                LogFile.write("[screen] \(answer, privacy: .public) pressed")
                // A delete that can't be written leaves the albums in the grid.
                // LibraryFile logs why.
                try? withAnimation {
                    try store.delete(albums)
                    deleted()
                }
            }
        } message: {
            if let one {
                Text("\u{201C}\(one.displayTitle)\u{201D} stays in Apple Music.")
            } else {
                Text("They stay in Apple Music.")
            }
        }
    }
}
