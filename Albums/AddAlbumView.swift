import Accessibility
import SwiftUI
import UniformTypeIdentifiers

/// Adding an album by pasting its link, for when the share sheet isn't handy.
/// The sheet takes the system's own size, with no detents: 580 x 660 pt on the
/// iPad, as Contacts' New Contact and Reminders' New List are, and full height
/// on the iPhone (finding L4 of Albums' look audit).
struct AddAlbumView: View {
    @Environment(AlbumStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.colorSchemeContrast) private var contrast
    @State private var text = ""
    @State private var isLooking = false
    @State private var problem: String?
    /// The paste or lookup in progress, canceled with the sheet so a closed sheet can't still save.
    @State private var lookupTask: Task<Void, Never>?
    @FocusState private var isFieldFocused: Bool

    var body: some View {
        NavigationStack {
            ScrollViewReader { list in
                form
                    // At the accessibility text sizes the line about the link
                    // can come up behind the keyboard, so the page scrolls to
                    // it, as Ammy's does to the line under its URL.
                    .onChange(of: problem) { _, problem in
                        if problem != nil { withAnimation { list.scrollTo(Self.problemLine) } }
                    }
            }
        }
    }

    private static let problemLine = "problem"

    private var form: some View {
        Form {
            Section {
                // The prompt shows the format (HIG, Writing). VoiceOver
                // calls the field by its label, which the title alone
                // doesn't give it beside a prompt (iOS 27.2).
                TextField("Link", text: $text, prompt: Text("music.apple.com/…"))
                    .accessibilityLabel("Link")
                    .keyboardType(.URL)
                    .textContentType(.URL)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .submitLabel(.done)
                    .focused($isFieldFocused)
                    .onSubmit {
                        LogFile.write("[screen] Done pressed on the keyboard")
                        add()
                    }
                    .disabled(isLooking)

                // PasteButton reads the clipboard without iOS asking for permission first.
                PasteButton(supportedContentTypes: [.url, .plainText]) { providers in
                    LogFile.write("[screen] Paste pressed, with \(providers.count) item(s) of type \(typeIdentifiers: SharedItemReader.types(of: providers))")
                    lookupTask?.cancel()
                    lookupTask = Task { await paste(providers) }
                }
                .labelStyle(.titleAndIcon)
                .buttonBorderShape(.capsule)
                // iOS draws the button's word white on every blue. With
                // Increase Contrast on, dark mode's blue is a light one,
                // where the word has 2.9 to 1. Light mode's button for that
                // setting has 4.6 (iOS 27.2). iOS lightens a tint's color
                // there, so a darker tint doesn't help.
                .environment(\.colorScheme, contrast == .increased ? .light : colorScheme)
                .disabled(isLooking)
            } footer: {
                Text("Paste a link to an album or song. In Apple Music, tap Share, and then tap Copy.")
            }

            if let problem {
                Section {
                    Label(problem, systemImage: "exclamationmark.triangle.fill")
                        // In a form's rows `.secondary` ignores Increase
                        // Contrast, and this follows it.
                        .foregroundStyle(Color.secondary)
                        // Touch and hold offers Copy (HIG, Labels). A menu
                        // rather than `.textSelection`, which took only the
                        // word under the finger and cut the text off at the
                        // accessibility sizes (iOS 27.2, lab run 52043650670).
                        .contextMenu {
                            Button("Copy", systemImage: "document.on.document") {
                                UIPasteboard.general.string = problem
                                LogFile.write("[screen] Copy pressed for the line about the link")
                            }
                        }
                        .id(Self.problemLine)
                }
            }
        }
        .navigationTitle("Add Album")
        .navigationBarTitleDisplayMode(.inline)
        // Apple's X and checkmark, as Contacts' New Contact, Calendar's
        // New Event and Reminders' New List have them in iOS 27.2 (finding
        // L2 of Albums' look audit). SwiftUI labels them, so VoiceOver
        // reads "Close" and "Done".
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button(role: .close) {
                    LogFile.write("[screen] Close pressed in Add Album")
                    lookupTask?.cancel()
                    dismiss()
                }
            }
            ToolbarItem(placement: .confirmationAction) {
                if isLooking {
                    ProgressView()
                } else {
                    Button(role: .confirm) {
                        LogFile.write("[screen] Done pressed in Add Album")
                        add()
                    }
                    .disabled(text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
        .onAppear { isFieldFocused = true }
        // Swiping the sheet away doesn't go through the X.
        .onDisappear { lookupTask?.cancel() }
        // Every line goes in the log file when the sheet appears, and
        // each line again whenever it changes.
        .onChange(of: recorded, initial: true) { old, new in
            LogFile.writeChanges(from: old, to: new)
        }
    }

    /// What the sheet shows, one line each, for the log file.
    private var recorded: [LogMessage] {
        [
            "Add Album field = \(text)",
            "Add Album looking up = \(isLooking ? "True" : "False", privacy: .public)",
            "Add Album problem = \(problem ?? "")",
        ]
    }

    private func paste(_ providers: [NSItemProvider]) async {
        let urls = await SharedItemReader.urls(from: providers)
        // Canceling doesn't interrupt the clipboard read, so check afterward
        // whether this paste was canceled during it.
        guard !Task.isCancelled else { return }
        guard let link = SharedItemReader.bestLink(in: urls) else {
            report("Copy a link to an album or song in Apple Music, and then tap Paste.")
            return
        }
        text = link.url.absoluteString
        add()
    }

    private func add() {
        guard !isLooking else { return }
        guard let link = SharedItemReader.bestLink(in: AppleMusicLink.urls(in: text)) else {
            report("Enter a link to an album or song in Apple Music.")
            return
        }
        problem = nil
        isLooking = true
        // Any paste still reading the clipboard is canceled first, so the
        // lookup below is the only task that can save.
        lookupTask?.cancel()
        lookupTask = Task {
            defer { isLooking = false }
            // The X can come after the lookup has answered, so every path
            // checks first. A canceled add saves nothing, not even a pending one.
            do {
                let album = try await AlbumMetadataService().fetchAlbum(for: link)
                guard !Task.isCancelled else { return }
                switch try store.add(album) {
                case .added:
                    dismiss()
                case .alreadySaved(let existing):
                    report("\u{201C}\(existing.displayTitle)\u{201D} is already in your library.")
                }
            } catch let error as AlbumMetadataService.LookupError where error.isRetryable {
                guard !Task.isCancelled else { return }
                // The link is good; keep it and fill in the details once Apple Music answers.
                do {
                    if case .alreadySaved = try store.add(.pending(for: link)) {
                        report("That album is already in your library.")
                    } else {
                        dismiss()
                    }
                } catch {
                    report(error.localizedDescription)
                }
            } catch {
                // Also where a library that couldn't be written ends up.
                guard !Task.isCancelled else { return }
                report(error.localizedDescription)
            }
        }
    }

    /// Shows `message` under the field and announces it. VoiceOver doesn't
    /// read the section as it appears, and a message that repeats changes
    /// nothing on screen.
    private func report(_ message: String) {
        problem = message
        AccessibilityNotification.Announcement(message).post()
    }
}
