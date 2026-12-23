import Foundation
import Observation
import UIKit

/// Saves whatever was shared, as quickly as it can, then closes the extension.
/// With VoiceOver on, the close button closes it instead.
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
        LogFile.write("[share] shared \(providers.count) item(s) of type \(SharedItemReader.types(of: providers), privacy: .public), and \(texts.count) post text(s)")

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
            finish(after: .seconds(1.4))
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
            finish(after: .seconds(1.4))
        } catch let error as AlbumMetadataService.LookupError where error.isRetryable {
            guard !isFinished else { return }
            LogFile.write("[share] saving \(link.url.absoluteString) without details: \(error)")
            do {
                try store.add(.pending(for: link))
                phase = .savedForLater
                finish(after: .seconds(2.5))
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

    /// Closes the extension `delay` after a result. The 1.4 and 2.5 second
    /// delays its callers pass were chosen in the first version. Nobody
    /// measured them, and iOS has no system value for them.
    private func finish(after delay: Duration) {
        // Closing on a timer would cut off VoiceOver's announcement of the
        // result, so with VoiceOver on, only the close button closes the sheet.
        if UIAccessibility.isVoiceOverRunning {
            LogFile.write("[share] VoiceOver is on, so only the close button closes the sheet")
            return
        }
        finishTask?.cancel()
        finishTask = Task {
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
