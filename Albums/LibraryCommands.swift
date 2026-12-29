import SwiftUI

extension FocusedValues {
    /// Whether the library's Add Album page is open. Nil while it can't open,
    /// because it's open already, the library is selecting, or the App
    /// Analytics page is over the library.
    @Entry var isAddingAlbum: Binding<Bool>?
    /// Whether the library's search field has the keyboard. Nil while the Add
    /// Album page or the App Analytics page covers the field.
    @Entry var isSearchFocused: FocusState<Bool>.Binding?
}

/// What the iPad's menu bar has for the library, each with the keyboard
/// shortcut that Apple's Human Interface Guidelines, Keyboards, give it.
struct LibraryCommands: Commands {
    @FocusedValue(\.isAddingAlbum) private var isAddingAlbum
    @FocusedValue(\.isSearchFocused) private var isSearchFocused

    var body: some Commands {
        CommandGroup(replacing: .newItem) {
            Button("Add Album…") {
                LogFile.write("[screen] chose Add Album in the menu bar or pressed Command-N")
                isAddingAlbum?.wrappedValue = true
            }
            .keyboardShortcut("n")
            .disabled(isAddingAlbum == nil)
        }
        // Where Photos and Reminders have it. Without the section its key does
        // nothing, and in place of .textEditing the item isn't in the menu at
        // all (iPadOS 27.2).
        CommandGroup(after: .pasteboard) {
            Section {
                Button("Search", systemImage: "magnifyingglass") {
                    LogFile.write("[screen] chose Search in the menu bar or pressed Command-F")
                    isSearchFocused?.wrappedValue = true
                }
                .labelStyle(.titleAndIcon)
                .keyboardShortcut("f")
                .disabled(isSearchFocused == nil)
            }
        }
    }
}
