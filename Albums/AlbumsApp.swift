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
        // Albums' page in the Settings app shows the version under Share Log
        // with Developer, since Dec 23, 2026, as the owner asked: "and
        // actually put diagnostic data with version". Settings.bundle can
        // only read it from the app's defaults.
        UserDefaults.standard.set(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String, forKey: "Version")
        // LAB (log-sharing-lab): never merged. The lab gives an address that answers nothing, so the log stays on the simulator.
        if let lab = UserDefaults.standard.string(forKey: "labLogReceiver") {
            LogSharing.receiver = lab
            LogFile.write("[lab] log sharing sends to \(lab, privacy: .public)")
        }
        // The listing's pictures show albums from Apple's catalog in a library of their own (DemoLibrary).
        _store = State(initialValue: AlbumStore(fileURL: DemoLibrary.makeFile() ?? AlbumStore.defaultFileURL))
    }

    var body: some Scene {
        WindowGroup {
            LibraryView()
                .environment(store)
                .logSharingPage()
        }
        .onChange(of: scenePhase) { _, phase in
            // ScenePhase's own case names: active, inactive and background.
            LogFile.write("[app] \(phase)")
            // Log sharing sends when Albums comes to the front and when it
            // leaves the screen, at most once an hour. The Settings app may
            // have changed its setting meanwhile.
            if phase == .active { LogSharing.apply() }
            if phase != .inactive { LogSharing.sendIfDue() }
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
