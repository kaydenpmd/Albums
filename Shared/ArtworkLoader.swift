import ImageIO
import UIKit

/// Loads album artwork: memory cache, then file in the shared container, then Apple's image CDN.
///
/// Artwork fetched by the share extension is written to the shared container, so the app can
/// show it right away (and offline).
@MainActor
final class ArtworkLoader {
    static let shared = ArtworkLoader()

    /// Pixel size of the artwork kept on disk; views downsample from it. Sized
    /// for the largest place a cover appears at the usual text sizes, the share
    /// sheet's 220 pt card, on a 3× screen.
    nonisolated static let storedPixelSize = 700
    /// The same for the accessibility text sizes, where a cover in the grid is
    /// about 350 pt wide on an iPhone. Only a view that asks for more than
    /// `storedPixelSize` gets this file.
    nonisolated static let largeStoredPixelSize = 1050

    private let memory = NSCache<NSString, UIImage>()
    private var inFlight: [String: Task<UIImage?, Never>] = [:]

    private init() {
        memory.totalCostLimit = 64 * 1024 * 1024
    }

    /// Synchronous memory-cache hit, so cells scrolling back into view don't flash a placeholder.
    func cachedImage(for album: Album, pixelSize: Int) -> UIImage? {
        memory.object(forKey: Self.cacheKey(album.id, pixelSize) as NSString)
    }

    /// The cover from memory or from its file, for a drag, whose pictures can't
    /// wait. iOS empties the memory when the app leaves the screen.
    func savedImage(for album: Album, pixelSize: Int) -> UIImage? {
        cachedImage(for: album, pixelSize: pixelSize)
            ?? [Self.storedPixelSize, Self.largeStoredPixelSize].lazy
                .compactMap { Self.downsample(Self.fileURL(for: album.id, storedSize: $0), maxPixelSize: pixelSize) }
                .first
    }

    func image(for album: Album, pixelSize: Int) async -> UIImage? {
        let key = Self.cacheKey(album.id, pixelSize)
        if let image = memory.object(forKey: key as NSString) { return image }
        if let task = inFlight[key] { return await task.value }

        let task = Task.detached(priority: .userInitiated) {
            await Self.loadImage(for: album, pixelSize: pixelSize)
        }
        inFlight[key] = task
        let image = await task.value
        inFlight[key] = nil
        if let image {
            memory.setObject(image, forKey: key as NSString, cost: pixelSize * pixelSize * 4)
        }
        return image
    }

    nonisolated static func removeArtwork(for albumID: Album.ID) {
        for storedSize in [storedPixelSize, largeStoredPixelSize] {
            try? FileManager.default.removeItem(at: fileURL(for: albumID, storedSize: storedSize))
        }
    }

    // MARK: - Loading

    private nonisolated static func loadImage(for album: Album, pixelSize: Int) async -> UIImage? {
        if pixelSize > storedPixelSize,
           let image = await loadImage(for: album, pixelSize: pixelSize, storedSize: largeStoredPixelSize) {
            return image
        }
        // Also what shows without a connection when only this file is here.
        return await loadImage(for: album, pixelSize: pixelSize, storedSize: storedPixelSize)
    }

    private nonisolated static func loadImage(for album: Album, pixelSize: Int, storedSize: Int) async -> UIImage? {
        guard let file = await localFile(for: album, storedSize: storedSize) else { return nil }
        if let image = downsample(file, maxPixelSize: pixelSize) {
            return image
        }
        // Unreadable file: remove it so the next attempt downloads a fresh copy.
        try? FileManager.default.removeItem(at: file)
        LogFile.write("[artwork] couldn't read the saved \(storedSize) px cover of \(album.logName), so it was removed")
        return nil
    }

    private nonisolated static func localFile(for album: Album, storedSize: Int) async -> URL? {
        let file = fileURL(for: album.id, storedSize: storedSize)
        if FileManager.default.fileExists(atPath: file.path(percentEncoded: false)) {
            return file
        }
        guard let remote = album.artworkURL(pixelSize: storedSize) else { return nil }
        let started = ContinuousClock.now
        do {
            // Bounded, because the share sheet waits on this before closing.
            let (data, response) = try await URLSession.shared.data(for: URLRequest(url: remote, timeoutInterval: 10))
            let status = (response as? HTTPURLResponse)?.statusCode ?? 0
            guard status == 200,
                  let source = CGImageSourceCreateWithData(data as CFData, nil),
                  CGImageSourceGetCount(source) > 0
            else {
                LogFile.write("[artwork] the \(storedSize) px cover of \(album.logName) answered \(status) in \(LogFile.milliseconds(since: started)) ms, with no image this can read")
                return nil
            }
            try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
            try data.write(to: file, options: .atomic)
            LogFile.write("[artwork] downloaded the \(storedSize) px cover of \(album.logName) in \(LogFile.milliseconds(since: started)) ms, \(data.count / 1024) KB")
            return file
        } catch {
            LogFile.write("[artwork] couldn't download or save the \(storedSize) px cover of \(album.logName) after \(LogFile.milliseconds(since: started)) ms: \(error)")
            return nil
        }
    }

    /// Decodes the image at no more than `maxPixelSize` on its longest side, which keeps memory
    /// use low compared with decoding the full file and letting SwiftUI scale it down.
    private nonisolated static func downsample(_ url: URL, maxPixelSize: Int) -> UIImage? {
        let sourceOptions = [kCGImageSourceShouldCache: false] as CFDictionary
        guard let source = CGImageSourceCreateWithURL(url as CFURL, sourceOptions) else { return nil }
        let thumbnailOptions = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixelSize,
        ] as CFDictionary
        guard let image = CGImageSourceCreateThumbnailAtIndex(source, 0, thumbnailOptions) else { return nil }
        return UIImage(cgImage: image)
    }

    private nonisolated static func fileURL(for albumID: Album.ID, storedSize: Int) -> URL {
        let safeName = String(albumID.unicodeScalars.filter { CharacterSet.alphanumerics.contains($0) || $0 == "-" })
        // The size is in the name so that each size has its own file, and so
        // that changing one fetches covers again instead of reusing smaller ones.
        return AppGroup.containerURL
            .appending(path: "Artwork", directoryHint: .isDirectory)
            .appending(path: "\(safeName)-\(storedSize).jpg")
    }

    private nonisolated static func cacheKey(_ albumID: Album.ID, _ pixelSize: Int) -> String {
        "\(albumID)@\(pixelSize)"
    }
}
