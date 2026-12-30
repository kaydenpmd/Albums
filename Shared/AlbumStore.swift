import Foundation
import Observation

/// The saved library. Backed by a JSON file in the App Group container that the app and the
/// share extension both write to, so every change is a coordinated read-modify-write of the
/// file rather than an overwrite from memory.
@MainActor
@Observable
final class AlbumStore {
    enum AddOutcome {
        case added(Album)
        case alreadySaved(Album)

        /// What to say when there was nothing to add.
        var problem: String? {
            guard case .alreadySaved(let existing) = self else { return nil }
            return existing.isPending
                ? "That album is already in your library."
                : "\u{201C}\(existing.displayTitle)\u{201D} is already in your library."
        }
    }

    private(set) var albums: [Album] = []

    private let fileURL: URL
    private var isResolvingPending = false

    init(fileURL: URL = AlbumStore.defaultFileURL) {
        self.fileURL = fileURL
        reload()
    }

    nonisolated static var defaultFileURL: URL {
        AppGroup.containerURL.appending(path: "Library.json")
    }

    /// Picks up changes made by the other process (such as albums saved from the share sheet).
    func reload() {
        let loaded = LibraryFile.read(at: fileURL)
        LogFile.write("[library] read \(loaded.count) albums, \(loaded.count(where: \.isPending)) of them waiting for details")
        if loaded != albums {
            albums = loaded
        }
    }

    func album(withID id: Album.ID) -> Album? {
        albums.first { $0.id == id }
    }

    /// Saves `album`, unless it's already saved. Saving the details of an album
    /// that is still waiting for them (see `Album.pending(for:)`) fills them in,
    /// and so does saving the album of a song that is waiting as "song-<id>".
    /// Throws when the library can't be written, and then `albums` doesn't change.
    @discardableResult
    func add(_ album: Album) throws -> AddOutcome {
        var outcome = AddOutcome.added(album)
        var action = "added"
        try mutate { list in
            if let index = list.firstIndex(where: { $0.id == album.id }) {
                if list[index].isPending, !album.isPending {
                    list[index] = list[index].updatingDetails(from: album)
                    outcome = .added(list[index])
                    action = "filled in the details of"
                } else {
                    outcome = .alreadySaved(list[index])
                    action = "already had"
                }
            } else {
                list.append(album)
            }
            // A song waiting as "song-<id>" whose album this is: the album
            // replaces it now.
            guard !album.isPending else { return }
            let songIDs = Set(album.tracks.map { "song-\($0.id)" })
            list.removeAll { $0.isPending && songIDs.contains($0.id) }
        }
        // A write that fails throws above, and LibraryFile logs it.
        LogFile.write("[library] \(action, privacy: .public) \(album.logName)")
        return outcome
    }

    /// Looks up the album that `link` leads to and saves it. When Apple Music
    /// can't be reached, the link is good, so it's saved, and the details come
    /// once Apple Music answers (`resolvePendingAlbums`). A canceled task saves
    /// nothing.
    func addAlbum(for link: AppleMusicLink) async throws -> AddOutcome {
        let album: Album
        do {
            album = try await AlbumMetadataService().fetchAlbum(for: link)
        } catch let error as AlbumMetadataService.LookupError where error.isRetryable {
            LogFile.write("[library] saving \(link.url.absoluteString) without details: \(error)")
            album = .pending(for: link)
        }
        try Task.checkCancellation()
        return try add(album)
    }

    /// Throws when the library can't be written, and then `albums` doesn't change.
    func delete(_ deleted: [Album]) throws {
        let ids = Set(deleted.map(\.id))
        try mutate { list in list.removeAll { ids.contains($0.id) } }
        for album in deleted {
            ArtworkLoader.removeArtwork(for: album.id)
            LogFile.write("[library] deleted \(album.logName)")
        }
    }

    /// Fetches details for albums the share extension saved while offline.
    func resolvePendingAlbums(using service: AlbumMetadataService = AlbumMetadataService()) async {
        let waiting = albums.filter(\.isPending)
        guard !isResolvingPending, !waiting.isEmpty else { return }
        isResolvingPending = true
        defer { isResolvingPending = false }
        LogFile.write("[library] looking up \(waiting.count) albums waiting for details")
        let started = ContinuousClock.now

        for pending in waiting {
            guard let link = AppleMusicLink(url: pending.url) else {
                LogFile.write("[library] \(pending.logName) has a link that isn't Apple Music's: \(pending.url.absoluteString)")
                continue
            }
            let fetched: Album
            do {
                fetched = try await service.fetchAlbum(for: link)
            } catch is CancellationError {
                LogFile.write("[library] stopped looking up albums waiting for details, because the lookup was canceled")
                return
            } catch {
                // It waits for the next activation or refresh.
                LogFile.write("[library] \(pending.logName) is still waiting for details: \(error)")
                continue
            }
            LogFile.write("[library] looked up \(pending.id) and found \(fetched.logName)")
            // A failed write leaves the album waiting for the next try.
            // LibraryFile logs why.
            try? mutate { list in
                guard let index = list.firstIndex(where: { $0.id == pending.id }) else { return }
                if fetched.id != pending.id, list.contains(where: { $0.id == fetched.id }) {
                    // A song link that turned out to be an album that's already saved.
                    list.remove(at: index)
                } else {
                    list[index] = list[index].updatingDetails(from: fetched)
                }
            }
        }
        LogFile.write("[library] looked up the albums waiting for details in \(LogFile.milliseconds(since: started)) ms")
    }

    private func mutate(_ change: @escaping (inout [Album]) -> Void) throws {
        albums = try LibraryFile.update(at: fileURL, change)
    }
}

// MARK: - File access

/// Reads and writes `Library.json` under `NSFileCoordinator`, which serializes access between
/// the app and the share extension.
enum LibraryFile {
    private struct Contents: Codable {
        var version = 1
        var albums: [Album]
    }

    /// Decodes each album on its own, so one bad entry can't stop the rest of the library from loading.
    private struct LossyContents: Decodable {
        var albums: [Album]

        private struct LossyAlbum: Decodable {
            let album: Album?
            init(from decoder: Decoder) throws {
                album = try? decoder.singleValueContainer().decode(Album.self)
            }
        }

        private enum CodingKeys: String, CodingKey { case albums }

        init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            albums = try container.decode([LossyAlbum].self, forKey: .albums).compactMap(\.album)
        }
    }

    static func read(at url: URL) -> [Album] {
        var result: [Album] = []
        var coordinationError: NSError?
        NSFileCoordinator().coordinate(readingItemAt: url, options: [], error: &coordinationError) { readURL in
            result = decode(at: readURL)
        }
        if let coordinationError {
            // Coordination failed, so the accessor never ran. Read the file without it.
            LogFile.write("[library] couldn't coordinate reading the library, so reading it without coordination: \(coordinationError)")
            result = decode(at: url)
        }
        return result
    }

    /// Applies `change` to the library on disk and returns the result. Throws
    /// when the changed library can't be written.
    static func update(at url: URL, _ change: @escaping (inout [Album]) -> Void) throws -> [Album] {
        var result: Result<[Album], Error>?
        var coordinationError: NSError?
        NSFileCoordinator().coordinate(writingItemAt: url, options: .forMerging, error: &coordinationError) { writeURL in
            result = Result { try apply(change, at: writeURL) }
        }
        if let result {
            return try result.get()
        }
        // Coordination failed, so the accessor never ran. Change the file without it.
        let given: LogMessage = coordinationError.map { "\($0)" } ?? "no error given"
        LogFile.write("[library] couldn't coordinate writing the library, so writing it without coordination: \(given)")
        return try apply(change, at: url)
    }

    private static func apply(_ change: (inout [Album]) -> Void, at url: URL) throws -> [Album] {
        var albums = decode(at: url)
        change(&albums)
        try write(albums, to: url)
        return albums
    }

    private static func decode(at url: URL) -> [Album] {
        let data: Data
        do {
            data = try Data(contentsOf: url)
        } catch {
            // No file yet is an empty library. Anything else is worth a line.
            if (error as? CocoaError)?.code != .fileReadNoSuchFile {
                LogFile.write("[library] couldn't read \(url.lastPathComponent, privacy: .public): \(error)")
            }
            return []
        }
        guard !data.isEmpty else { return [] }
        do {
            return try JSONDecoder().decode(LossyContents.self, from: data).albums
        } catch {
            // Never silently overwrite a library we can't read. Set it aside first.
            let backup = url.deletingLastPathComponent()
                .appending(path: "Library-unreadable-\(Int(Date.now.timeIntervalSince1970)).json")
            do {
                try FileManager.default.moveItem(at: url, to: backup)
                LogFile.write("[library] couldn't decode \(url.lastPathComponent, privacy: .public), so it was moved to \(backup.lastPathComponent, privacy: .public): \(error)")
            } catch let moveError {
                LogFile.write("[library] couldn't decode \(url.lastPathComponent, privacy: .public): \(error). It couldn't be moved aside either: \(moveError)")
            }
            return []
        }
    }

    private static func write(_ albums: [Album], to url: URL) throws {
        do {
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            let data = try JSONEncoder().encode(Contents(albums: albums))
            try data.write(to: url, options: .atomic)
        } catch {
            LogFile.write("[library] couldn't save the library to \(url.path(percentEncoded: false)): \(error)")
            throw error
        }
    }
}
