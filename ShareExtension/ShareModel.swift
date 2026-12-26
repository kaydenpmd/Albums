import Foundation
import Observation
import UIKit

/// Saves whatever was shared, as quickly as it can, then closes the extension.
/// With VoiceOver or Switch Control on, the close button closes it instead, and
/// so it does whenever the sheet has something to read besides the album.
@MainActor
@Observable
final class ShareModel {
    enum Phase: Equatable {
        case looking
        case saved(Album)
        case alreadySaved(Album)
        /// Apple Music couldn't be reached, so only the link was saved. The app
        /// fills in the details the next time it opens.
        case savedForLater
        case failed(String)
    }

    private(set) var phase: Phase = .looking

    @ObservationIgnored var onFinish: () -> Void = {}
    @ObservationIgnored var onCancel: () -> Void = {}
    @ObservationIgnored private var finishTask: Task<Void, Never>?
    /// Set once the extension has been told to close, by the close button or
    /// the timer. Checked after every wait, so a lookup that finishes after
    /// the close button canceled it doesn't save anything.
    @ObservationIgnored private var isFinished = false

    func save(from providers: [NSItemProvider], texts: [String]) async {
        let started = ContinuousClock.now
        defer { LogFile.write("[share] finished in \(LogFile.milliseconds(since: started)) ms") }

        // Logged because what each app passes to a share extension isn't documented
        // anywhere; this line is the record of what actually arrived.
        LogFile.write("[share] shared \(providers.count) item(s) of type \(typeIdentifiers: SharedItemReader.types(of: providers)), and \(texts.count) post text(s)")

        guard AppGroup.isShared else {
            LogFile.write("[share] share extension has no app group; refusing to save into a library the app can't see")
            phase = .failed("This copy of Albums has no App Group, so it can’t add what you share. Reinstall Albums with an app that supports App Groups, such as AltStore or SideStore.")
            return
        }

        var urls = await SharedItemReader.urls(from: providers)
        urls += texts.flatMap { AppleMusicLink.urls(in: $0) }
        guard !isFinished else { return }
        guard let link = SharedItemReader.bestLink(in: urls) else {
            LogFile.write("[share] no Apple Music link among: \(urls.map(\.absoluteString).joined(separator: " "))")
            phase = .failed("Share an album or song from Apple Music.")
            return
        }

        let store = AlbumStore()
        // An album link names the album, so a repeat needs no lookup at all,
        // unless what's saved is still waiting for its details.
        if case .album(let id) = link.target, let existing = store.album(withID: id), !existing.isPending {
            LogFile.write("[share] \(existing.logName) is already saved, so there was no lookup")
            phase = .alreadySaved(existing)
            finish()
            return
        }

        do {
            let album = try await AlbumMetadataService().fetchAlbum(for: link)
            guard !isFinished else { return }
            switch try store.add(album) {
            case .added(let added):
                phase = .saved(added)
                // On disk before the extension closes, so the app shows it
                // at once. Joins the card's own load rather than fetching twice.
                _ = await ArtworkLoader.shared.image(for: added, pixelSize: ArtworkLoader.storedPixelSize)
            case .alreadySaved(let existing):
                phase = .alreadySaved(existing)
            }
            finish()
        } catch let error as AlbumMetadataService.LookupError where error.isRetryable {
            guard !isFinished else { return }
            LogFile.write("[share] saving \(link.url.absoluteString) without details: \(error)")
            do {
                try store.add(.pending(for: link))
                // No timer here. The sheet has two sentences to read, and it
                // closed after 2.5 seconds until Dec 26, 2026.
                phase = .savedForLater
            } catch {
                phase = .failed(error.localizedDescription)
            }
        } catch {
            // Also where a library that couldn't be written ends up.
            guard !isFinished else { return }
            phase = .failed(error.localizedDescription)
        }
    }

    /// The close button's X. While the album is looked up it cancels, as the X
    /// does in Calendar's New Event and in Reminders' own share extension, and
    /// after that it closes the sheet, which has nothing left to save.
    func closePressed() {
        if phase == .looking {
            close(with: onCancel, because: "Close pressed while the album was looked up")
        } else {
            close(with: onFinish, because: "Close pressed")
        }
    }

    /// Closes the extension a moment after the album's card comes up. The 1.4
    /// seconds were chosen in the first version. Nobody measured them, and iOS
    /// has no system value for them.
    private func finish() {
        // Closing on a timer would cut off VoiceOver's announcement of the
        // result, and Switch Control needs longer to read the card, so with
        // either on, only the close button closes the sheet.
        if UIAccessibility.isVoiceOverRunning || UIAccessibility.isSwitchControlRunning {
            LogFile.write("[share] \(UIAccessibility.isVoiceOverRunning ? "VoiceOver" : "Switch Control") is on, so only the close button closes the sheet")
            return
        }
        finishTask?.cancel()
        finishTask = Task {
            let delay = Duration.seconds(1.4)
            try? await Task.sleep(for: delay)
            guard !Task.isCancelled else { return }
            close(with: onFinish, because: "closing on its own, \(delay, privacy: .public) after the result")
        }
    }

    /// Closes the extension once, by the close button or the timer, whichever
    /// comes first. The log line is on disk before the extension closes,
    /// because iOS can end the extension's process soon after.
    private func close(with handler: () -> Void, because reason: LogMessage) {
        guard !isFinished else { return }
        isFinished = true
        finishTask?.cancel()
        LogFile.write("[share] \(reason)")
        LogFile.flush()
        handler()
    }
}
