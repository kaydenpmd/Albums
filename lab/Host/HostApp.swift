import SwiftUI
import UniformTypeIdentifiers

// LAB (albums-lab, Dec 29, 2026): never merged. The UI tests belong to this app. Its button opens iOS's share sheet for an album's link, for the test of Albums' share extension. With -bench YES it has things to drag into Albums, and a place that says what was dropped on it.
@main
struct HostApp: App {
    private let link = URL(string: UserDefaults.standard.string(forKey: "link") ?? "https://music.apple.com/us/album/1440881047")!

    var body: some Scene {
        WindowGroup {
            if let kind = UserDefaults.standard.string(forKey: "grid") {
                Group {
                    if kind == "pointer" { PointerPage().ignoresSafeArea() } else { FocusGrid(kind: kind) }
                }
                .onAppear { KeyboardState.start() }
            } else if let kind = UserDefaults.standard.string(forKey: "place") {
                PlacePage(kind: kind).task { await LinkData.check() }
            } else if let kind = UserDefaults.standard.string(forKey: "stack") {
                StackPage(kind: kind).ignoresSafeArea()
            } else if UserDefaults.standard.bool(forKey: "bench") {
                Bench()
            } else {
                ShareLink("Open Share Sheet", item: link)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(.black)
            }
        }
    }
}

struct Bench: View {
    @State private var got = "nothing yet"

    static let links = [
        "Album link": "https://music.apple.com/us/album/1871258329",
        "Song link": "https://music.apple.com/us/album/1440881047?i=1440881710",
        "Saved album": "https://music.apple.com/us/album/1753900450",
        "Web page": "https://www.apple.com/music/",
    ]
    static let texts = ["Text with a link": "Listen on Apple Music: https://music.apple.com/us/album/617154241", "Text": "Just words"]

    var body: some View {
        VStack(spacing: 8) {
            ForEach(Self.links.keys.sorted(), id: \.self) { name in
                item(name).onDrag { NSItemProvider(object: NSURL(string: Self.links[name]!)!) }
            }
            ForEach(Self.texts.keys.sorted(), id: \.self) { name in
                item(name).onDrag { NSItemProvider(object: Self.texts[name]! as NSString) }
            }
            TwoSongs().frame(maxWidth: .infinity).frame(height: 40)
            Text(got)
                .font(.footnote)
                .accessibilityIdentifier("got")
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(.indigo.opacity(0.4))
                .onDrop(of: [.data], isTargeted: nil) { providers in
                    got = "\(providers.count): " + providers.map { $0.registeredTypeIdentifiers.joined(separator: "+") + " '" + ($0.suggestedName ?? "") + "'" }.joined(separator: ", ")
                    for provider in providers {
                        _ = provider.loadObject(ofClass: URL.self) { url, error in
                            let line = url?.absoluteString ?? "\(String(describing: error))"
                            Task { @MainActor in got += "\n" + line }
                        }
                    }
                    return true
                }
        }
        .padding(12)
        .background(.black)
    }

    private func item(_ name: String) -> some View {
        Text(name).frame(maxWidth: .infinity, minHeight: 40).background(.gray.opacity(0.4)).accessibilityIdentifier(name)
    }
}
