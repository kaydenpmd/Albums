import SwiftUI
import UniformTypeIdentifiers

/// Adds what someone drops on the library, such as an album dragged from Music.
/// It takes what Add Album takes from the clipboard: a link, or text with a
/// link in it.
struct AlbumDrop: DropDelegate {
    /// Whether albums can be dragged into the library and out of it. That's on
    /// an iPad only, as the owner asked. iOS has it on an iPhone too.
    static let isOn = UIDevice.current.userInterfaceIdiom == .pad
    static let types: [UTType] = [.url, .plainText]

    let store: AlbumStore
    /// Gets what to say about the items that added nothing.
    let report: (String) -> Void

    /// The library doesn't take its own albums back.
    func validateDrop(info: DropInfo) -> Bool {
        Self.isOn && !info.hasItemsConforming(to: [.draggedAlbum])
    }

    /// iOS shows a plus sign on what is about to be copied.
    func dropUpdated(info: DropInfo) -> DropProposal? {
        DropProposal(operation: .copy)
    }

    func performDrop(info: DropInfo) -> Bool {
        let providers = info.itemProviders(for: Self.types)
        LogFile.write("[screen] dropped \(providers.count) item(s) of type \(typeIdentifiers: SharedItemReader.types(of: providers))")
        // An app can ask for what was dropped only until this returns, so
        // every item starts to load right here.
        let loads = providers.map { provider in
            Task.immediate { await SharedItemReader.urls(from: [provider]) }
        }
        Task {
            var added: Set<Album.ID> = []
            var problems: [String] = []
            for load in loads {
                // Several items can have the same thing wrong with them.
                if let problem = await add(from: load.value, added: &added), !problems.contains(problem) {
                    problems.append(problem)
                }
            }
            if !problems.isEmpty { report(problems.joined(separator: "\n")) }
        }
        return true
    }

    /// Adds the album that one item's links lead to, or says why it couldn't.
    /// `added` has the albums that this drop has added so far, because two songs
    /// dropped together can be from one album.
    private func add(from urls: [URL], added: inout Set<Album.ID>) async -> String? {
        guard let link = SharedItemReader.bestLink(in: urls) else {
            LogFile.write("[screen] no Apple Music link among: \(urls.map(\.absoluteString).joined(separator: " "))")
            return "Drag an album or song from Apple Music."
        }
        do {
            let outcome = try await store.addAlbum(for: link)
            switch outcome {
            case .added(let album): added.insert(album.id)
            case .alreadySaved(let album) where added.contains(album.id): return nil
            case .alreadySaved: break
            }
            return outcome.problem
        } catch {
            return error.localizedDescription
        }
    }
}
