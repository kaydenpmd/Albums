import SwiftUI

/// Album artwork in a square, with Apple Music's rounded corners and
/// music-note placeholder. A cover that isn't square is fitted, not
/// cropped, and centred, with its own rounded corners and nothing behind
/// it, as Ammy draws covers. Albums never alters artwork (CLAUDE.md).
///
/// A loaded cover has the owner's hairline for every picture: one device
/// pixel in the system separator colour, as in Ammy and the iOS page kit,
/// so a white cover stays distinct from a white page. Music draws at most
/// a barely darker 1 px edge, as the design library's Music notes record.
/// The placeholder isn't a picture, so it has none.
struct ArtworkView: View {
    let album: Album
    /// Pixel size to decode at; pick roughly the displayed size × screen scale.
    var pixelSize: Int = 600
    var cornerRadius: CGFloat = 7

    @Environment(\.displayScale) private var displayScale
    @State private var loadedImage: UIImage?

    var body: some View {
        let image = loadedImage ?? ArtworkLoader.shared.cachedImage(for: album, pixelSize: pixelSize)

        Color.clear
            .aspectRatio(1, contentMode: .fit)
            .overlay {
                if let image {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFit()
                        .clipShape(.rect(cornerRadius: cornerRadius, style: .continuous))
                        .overlay {
                            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                                .strokeBorder(Color(uiColor: .separator), lineWidth: 1 / displayScale)
                        }
                } else {
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(Color(.secondarySystemFill))
                        .overlay {
                            GeometryReader { proxy in
                                // The note at 30% of the side is an estimate, because
                                // Music's placeholder hasn't been measured.
                                Image(systemName: "music.note")
                                    .font(.system(size: proxy.size.width * 0.3))
                                    .foregroundStyle(.tertiary)
                                    .frame(width: proxy.size.width, height: proxy.size.height)
                            }
                        }
                }
            }
            .task(id: album.artworkURL) {
                if let image = await ArtworkLoader.shared.image(for: album, pixelSize: pixelSize) {
                    loadedImage = image
                }
            }
            .accessibilityHidden(true)
    }
}
