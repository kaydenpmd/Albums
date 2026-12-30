import Foundation
import UniformTypeIdentifiers

// LAB (albums-lab, Dec 30, 2026): never merged. What a dragged link is as data, and which ways read it. Albums' drop got data that `URL(dataRepresentation:)` read as something other than the link.
enum LinkData {
    static func check() async {
        let link = "https://music.apple.com/us/album/random-access-memories/617154241"
        let provider = NSItemProvider(object: NSURL(string: link)!)
        let types = provider.registeredTypeIdentifiers
        let data: Data = await withCheckedContinuation { (continuation: CheckedContinuation<Data, Never>) in
            _ = provider.loadDataRepresentation(forTypeIdentifier: UTType.url.identifier) { data, _ in continuation.resume(returning: data ?? Data()) }
        }
        var lines = ["a link gives \(types)"]
        let titled = NSURL(string: link)!
        for (name, value) in [("NSURL's own data", data), ("the link's text as data", Data(link.utf8)), ("words as data", Data("Just words".utf8))] {
            lines.append("\(name), \(value.count) bytes: \(String(decoding: value.prefix(120), as: UTF8.self).debugDescription)")
            lines.append("  URL(dataRepresentation:): \(URL(dataRepresentation: value, relativeTo: nil)?.absoluteString.prefix(120).description ?? "nothing")")
            do { lines.append("  NSURL.object(withItemProviderData:): \(try NSURL.object(withItemProviderData: value, typeIdentifier: UTType.url.identifier).absoluteString ?? "no string")") } catch { lines.append("  NSURL.object(withItemProviderData:) threw \(error)") }
        }
        let item: String = await withCheckedContinuation { (continuation: CheckedContinuation<String, Never>) in
            NSItemProvider(object: titled).loadItem(forTypeIdentifier: UTType.url.identifier, options: nil) { item, error in
                continuation.resume(returning: "\(item.map { String(describing: type(of: $0)) } ?? "nothing") \(String(describing: error))")
            }
        }
        lines.append("loadItem in the same app gives \(item)")
        lines.forEach(GridLog.write)
    }
}
