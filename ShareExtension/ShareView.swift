import Accessibility
import SwiftUI

/// What the share sheet shows: a spinner while the album is looked up, then the
/// album itself with a check, then it closes on its own. With VoiceOver or
/// Switch Control on, and when it has sentences to read, it stays until the
/// close button (see `ShareModel`).
struct ShareView: View {
    let model: ShareModel

    var body: some View {
        NavigationStack {
            content
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                // An estimate, with no reference and no system value.
                .padding(24)
                .animation(.snappy, value: model.phase)
                // VoiceOver doesn't read a result as it appears, so its status
                // is announced, and then the sentence under it, which says
                // what happened or what to do.
                .onChange(of: model.phase) { _, phase in
                    let status = Self.status(of: phase)
                    let spoken = Self.detail(of: phase).map { "\(status). \($0)" } ?? status
                    AccessibilityNotification.Announcement(spoken).post()
                }
                // Every line goes in the log file when the sheet appears, and
                // each line again whenever it changes.
                .onChange(of: recorded, initial: true) { old, new in
                    LogFile.writeChanges(from: old, to: new)
                }
                .navigationTitle("Albums")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    // Apple's close button with its X in both phases, as
                    // Calendar's New Event, Reminders' New List and Reminders'
                    // own share extension have it in iOS 27.2 (finding L2 of
                    // Albums' look audit). `closePressed()` says what it does
                    // in each phase.
                    ToolbarItem(placement: .cancellationAction) {
                        Button(role: .close) { model.closePressed() }
                    }
                }
        }
    }

    /// What the sheet shows, one line each, for the log file.
    private var recorded: [LogMessage] {
        var lines: [LogMessage] = ["Share status = \(Self.status(of: model.phase), privacy: .public)"]
        if case .failed(let message) = model.phase {
            lines.append("Share problem = \(message)")
        }
        return lines
    }

    /// The status line for each phase, shown on the sheet and announced.
    private static func status(of phase: ShareModel.Phase) -> String {
        switch phase {
        case .looking: "Finding Album…"
        case .saved: "Added to Albums"
        case .alreadySaved: "Already in Albums"
        case .savedForLater: "Added to Albums"
        case .failed: "Couldn’t Add to Albums"
        }
    }

    /// The sentence under the status, where the sheet shows one.
    private static func detail(of phase: ShareModel.Phase) -> String? {
        switch phase {
        case .savedForLater: unreachableDetail
        case .failed(let message): message
        default: nil
        }
    }

    private static let unreachableDetail = "Albums couldn’t reach Apple Music. The album’s details appear the next time you open Albums."

    @ViewBuilder
    private var content: some View {
        let phase = model.phase
        let status = Self.status(of: phase)
        switch phase {
        case .looking:
            ProgressView(status)
                .controlSize(.large)
        case .saved(let album):
            SavedAlbumCard(album: album, status: status, symbol: "checkmark.circle.fill")
        case .alreadySaved(let album):
            SavedAlbumCard(album: album, status: status, symbol: "checkmark.circle")
        case .savedForLater:
            ContentUnavailableView {
                Label(status, systemImage: "clock.arrow.circlepath")
            } description: {
                Text(Self.unreachableDetail)
            }
        case .failed(let message):
            ContentUnavailableView {
                Label(status, systemImage: "exclamationmark.triangle")
            } description: {
                // Touch and hold offers Copy (HIG, Labels).
                Text(message)
                    .textSelection(.enabled)
            }
        }
    }
}

/// The saved album. The 220 pt width goes with the 700 px artwork cache, as
/// CLAUDE.md says, and the 10 pt corners match the design library's estimate
/// of about 10 pt for Music's album page on iOS 26.4. The 20, 2 and 24 pt
/// gaps have no reference, and no system value exists for them.
///
/// At the accessibility text sizes the title and the artist take as many lines
/// as they need. Where that makes the card taller than the sheet, the cover is
/// half as wide, and then the text is the largest that fits, so that the status
/// is on screen before the sheet closes.
private struct SavedAlbumCard: View {
    let album: Album
    let status: String
    let symbol: String

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        ViewThatFits(in: .vertical) {
            card(coverWidth: 220)
            ForEach(typeSize.andSmaller, id: \.self) { size in
                card(coverWidth: 110)
                    .dynamicTypeSize(size)
            }
        }
    }

    private func card(coverWidth: CGFloat) -> some View {
        VStack(spacing: 0) {
            ArtworkView(album: album, pixelSize: ArtworkLoader.storedPixelSize, cornerRadius: 10)
                .frame(width: coverWidth)

            Text(album.displayTitle)
                .font(.title3.weight(.semibold))
                .multilineTextAlignment(.center)
                .lineLimit(typeSize.isAccessibilitySize ? nil : 2)
                .padding(.top, 20)

            Text(album.displayArtist)
                .font(.title3)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .lineLimit(typeSize.isAccessibilitySize ? nil : 1)
                .padding(.top, 2)

            Label(status, systemImage: symbol)
                .font(.headline)
                .foregroundStyle(.secondary)
                .padding(.top, 24)
        }
    }
}
