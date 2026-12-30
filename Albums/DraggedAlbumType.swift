import UniformTypeIdentifiers

extension UTType {
    /// On each album that a drag takes out of the library. No other app sees
    /// it. project.yml declares it.
    static let draggedAlbum = UTType(exportedAs: "com.local.albums.dragged-album")
}
