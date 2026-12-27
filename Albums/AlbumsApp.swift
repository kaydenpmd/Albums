import SwiftUI

@main
struct AlbumsApp: App {
    @State private var store: AlbumStore
    @Environment(\.scenePhase) private var scenePhase

    init() {
        // The log file's first line, which says what is running, goes in
        // ahead of this one, and the library's first read comes after it.
        LogFile.write("[app] started")
        SigningExpiry.log()
        // The system's gray X empties Add Album's field while someone types in
        // it. SwiftUI has no option for it, and its fields are UIKit's.
        UITextField.appearance().clearButtonMode = .whileEditing
        // The listing's pictures show albums from Apple's catalog in a library of their own (DemoLibrary).
        _store = State(initialValue: AlbumStore(fileURL: DemoLibrary.makeFile() ?? AlbumStore.defaultFileURL))
    }

    var body: some Scene {
        WindowGroup {
            LibraryView()
                .environment(store)
        }
        .commands { LibraryCommands() }
        .onChange(of: scenePhase) { _, phase in
            // ScenePhase's own case names: active, inactive and background.
            LogFile.write("[app] \(phase)")
            if phase == .background {
                LogFile.copyToDocuments()
            }
            guard phase == .active else { return }
            SigningExpiry.log()
            // Albums saved from the share sheet were written by the extension while the app wasn't active.
            store.reload()
            Task { await store.resolvePendingAlbums() }
        }
    }
}
