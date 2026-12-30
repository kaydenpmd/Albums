import Foundation
import UniformTypeIdentifiers

/// Pulls links out of shared or pasted items. The Music app shares a URL, but other apps hand
/// over text like "Listen on Apple Music: https://…", so text is searched for links too.
enum SharedItemReader {
    /// `nonisolated(nonsending)`, as the two loaders are, so that a `Task.immediate`
    /// starts to load the first item before it returns, which a drop needs (`AlbumDrop`).
    nonisolated(nonsending) static func urls(from providers: [NSItemProvider]) async -> [URL] {
        var urls: [URL] = []
        for provider in providers where provider.hasItemConformingToTypeIdentifier(UTType.url.identifier) {
            if let url = await loadURL(from: provider) {
                urls.append(url)
            }
        }
        for provider in providers where provider.hasItemConformingToTypeIdentifier(UTType.plainText.identifier) {
            if let text = await loadText(from: provider) {
                urls += AppleMusicLink.urls(in: text)
            }
        }
        return urls
    }

    /// The types the providers offer, for the log, such as public.url and
    /// public.plain-text.
    static func types(of providers: [NSItemProvider]) -> [String] {
        providers.flatMap(\.registeredTypeIdentifiers)
    }

    /// The first Apple Music link among `urls`, preferring albums and songs over other kinds of link.
    static func bestLink(in urls: [URL]) -> AppleMusicLink? {
        let links = urls.compactMap(AppleMusicLink.init(url:))
        return links.first { link in
            if case .unsupported = link.target { return false }
            return true
        } ?? links.first
    }

    private nonisolated(nonsending) static func loadURL(from provider: NSItemProvider) async -> URL? {
        await withCheckedContinuation { continuation in
            provider.loadItem(forTypeIdentifier: UTType.url.identifier, options: nil) { item, error in
                let url: URL?
                switch item {
                case let value as URL: url = value
                // A dropped link is a property list, which NSURL reads. It reads
                // the link's text as data too.
                case let value as Data: url = try? NSURL.object(withItemProviderData: value, typeIdentifier: UTType.url.identifier) as URL
                case let value as String: url = URL(string: value)
                default: url = nil
                }
                if url == nil { logUnreadable(item, as: UTType.url.identifier, error: error) }
                continuation.resume(returning: url)
            }
        }
    }

    private nonisolated(nonsending) static func loadText(from provider: NSItemProvider) async -> String? {
        await withCheckedContinuation { continuation in
            provider.loadItem(forTypeIdentifier: UTType.plainText.identifier, options: nil) { item, error in
                let text: String?
                switch item {
                case let value as String: text = value
                case let value as NSAttributedString: text = value.string
                case let value as Data: text = String(data: value, encoding: .utf8)
                case let value as URL: text = value.absoluteString
                default: text = nil
                }
                if text == nil { logUnreadable(item, as: UTType.plainText.identifier, error: error) }
                continuation.resume(returning: text)
            }
        }
    }

    /// An item that loaded as nothing this can read, with the class it came
    /// as, because what each app hands over isn't documented anywhere.
    private static func logUnreadable(_ item: (any NSSecureCoding)?, as typeIdentifier: String, error: (any Error)?) {
        let given = item.map { String(describing: type(of: $0)) } ?? "nothing"
        let failure: LogMessage = error.map { "\($0)" } ?? "no error given"
        LogFile.write("[items] couldn't read \(typeIdentifier: typeIdentifier) from \(given, privacy: .public): \(failure)")
    }
}

extension Error {
    /// True for errors that mean "no usable connection right now" rather than a bad link.
    var isConnectivityProblem: Bool {
        guard let error = self as? URLError else { return false }
        switch error.code {
        case .notConnectedToInternet, .networkConnectionLost, .timedOut, .cannotFindHost,
             .cannotConnectToHost, .dnsLookupFailed, .dataNotAllowed, .internationalRoamingOff,
             .callIsActive, .secureConnectionFailed:
            return true
        default:
            return false
        }
    }
}
