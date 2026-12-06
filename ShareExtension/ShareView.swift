import Accessibility
import SwiftUI

/// What the share sheet shows: a spinner while the album is looked up, then the
/// album itself with a check, then it closes on its own. With VoiceOver on,
/// Done closes it instead (see `ShareModel`).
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
                // is announced.
                .onChange(of: model.phase) { _, phase in
                    AccessibilityNotification.Announcement(Self.status(of: phase)).post()
                }
                // Every line goes in the log file when the sheet appears, and
                // each line again whenever it changes.
                .onChange(of: recorded, initial: true) { old, new in
                    LogFile.writeChanges(from: old, to: new)
                }
                .navigationTitle("Albums")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    if model.phase == .looking {
                        ToolbarItem(placement: .cancellationAction) {
                            Button("Cancel") { model.cancel() }
                        }
                    } else {
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Done") { model.done() }
                        }
                    }
                }
        }
    }

    /// What the sheet shows, one line each, for the log file.
    private var recorded: [String] {
        var lines = ["Share status = \(Self.status(of: model.phase))"]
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
        case .savedForLater: "Saved for Later"
        case .failed: "Couldn't Save"
        }
    }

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
                Text("Apple Music couldn't be reached, so the album's details will fill in the next time you open Albums.")
            }
        case .failed(let message):
            ContentUnavailableView {
                Label(status, systemImage: "exclamationmark.triangle")
            } description: {
                Text(message)
            }
        }
    }
}

/// The saved album. The 220 pt width goes with the 700 px artwork cache, as
/// CLAUDE.md says, and the 10 pt corners match the design library's estimate
/// of about 10 pt for Music's album page on iOS 26.4. The 20, 2 and 24 pt
/// gaps have no reference, and no system value exists for them.
private struct SavedAlbumCard: View {
    let album: Album
    let status: String
    let symbol: String

    var body: some View {
        VStack(spacing: 0) {
            ArtworkView(album: album, pixelSize: ArtworkLoader.storedPixelSize, cornerRadius: 10)
                .frame(width: 220)
                .shadow(color: .black.opacity(0.18), radius: 16, y: 8)

            Text(album.displayTitle)
                .font(.title3.weight(.semibold))
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .padding(.top, 20)

            Text(album.displayArtist)
                .font(.title3)
                .foregroundStyle(.tint)
                .multilineTextAlignment(.center)
                .lineLimit(1)
                .padding(.top, 2)

            Label(status, systemImage: symbol)
                .font(.headline)
                .foregroundStyle(.secondary)
                .symbolEffect(.bounce, options: .nonRepeating)
                .padding(.top, 24)
        }
        .transition(.scale(scale: 0.92).combined(with: .opacity))
    }
}
