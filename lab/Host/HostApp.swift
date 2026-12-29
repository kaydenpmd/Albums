import SwiftUI

// LAB (albums-lab, Dec 29, 2026): never merged. The UI tests belong to this app. Its button opens iOS's share sheet for an album's link, for the test of Albums' share extension.
@main
struct HostApp: App {
    private let link = URL(string: UserDefaults.standard.string(forKey: "link") ?? "https://music.apple.com/us/album/1440881047")!

    var body: some Scene {
        WindowGroup {
            ShareLink("Open Share Sheet", item: link)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(.black)
        }
    }
}
