import Foundation

/// Albums started with `-demoAlbumIDs <catalog IDs, separated by commas>` shows
/// those albums in place of the saved library, for the listing's pictures,
/// which are taken in the simulator (listing-pictures.yml). They go in a
/// library file of their own in the temporary folder, so the saved library is
/// never read or written. Each album starts out waiting for its details, as an
/// album saved from the share sheet while offline does, and the app looks it
/// up the same way. The first ID is the most recently added, so it comes first
/// in the grid. Nobody passes the argument on a phone, and without it nothing
/// here runs.
enum DemoLibrary {
    /// The catalog IDs passed with `-demoAlbumIDs`, in order, or none.
    private static let albumIDs: [String] = (UserDefaults.standard.string(forKey: "demoAlbumIDs") ?? "")
        .split(separator: ",")
        .map { $0.trimmingCharacters(in: .whitespaces) }
        .filter { !$0.isEmpty }

    /// True when Albums was started with `-demoAlbumIDs`. The library screen then leaves out its notice about a missing App Group, and each grid cell's accessibility identifier says when its cover shows (AlbumGridButton). CI builds the simulator app for the pictures with signing off, so it may have no App Group, and the demo library doesn't need one.
    static var isOn: Bool { !albumIDs.isEmpty }

    /// A new library file that holds the albums `-demoAlbumIDs` names, each
    /// waiting for its details, or nil when Albums wasn't started with it or
    /// the file can't be written. LibraryFile logs why it can't.
    static func makeFile() -> URL? {
        guard isOn else { return nil }
        let url = URL.temporaryDirectory.appending(path: "Demo-Library.json")
        try? FileManager.default.removeItem(at: url)
        let now = Date.now
        let albums = albumIDs.enumerated().compactMap { index, id -> Album? in
            // AppleMusicLink reads an album address whose ID isn't a number as
            // a link of a kind it doesn't support, so the target is checked too.
            guard let url = URL(string: "https://music.apple.com/us/album/\(id)"),
                  let link = AppleMusicLink(url: url),
                  case .album = link.target
            else {
                LogFile.write("[demo] \(id) isn't an album ID")
                return nil
            }
            var album = Album.pending(for: link)
            album.addedAt = now.addingTimeInterval(-Double(index))
            return album
        }
        guard (try? LibraryFile.update(at: url, { $0 = albums })) != nil else { return nil }
        LogFile.write("[demo] showing \(albums.count) albums from Apple's catalog in place of the library")
        if !AppGroup.isShared {
            LogFile.write("[demo] this install has no App Group, and the library leaves out its notice about that")
        }
        return url
    }
}
