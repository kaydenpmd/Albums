import SwiftUI

/// The bars while the library selects, as Files has them in iOS 27.2: Select
/// All and a checkmark at the top, and Share and Delete at the bottom, which
/// are off while nothing is chosen. In a wide window Select All is beside the
/// checkmark, and the bottom bar has words in place of symbols.
struct SelectingToolbar: ToolbarContent {
    /// The albums on the page, which Select All chooses.
    let shown: [Album]
    let chosen: [Album]
    let isWide: Bool
    @Binding var selection: Set<Album.ID>?
    @Binding var isAskingToDelete: Bool
    let store: AlbumStore

    var body: some ToolbarContent {
        ToolbarItem(placement: isWide ? .topBarTrailing : .topBarLeading) {
            Button(areAllChosen ? "Deselect All" : "Select All", action: chooseAllOrNone)
                .disabled(shown.isEmpty)
        }

        ToolbarItem(placement: .confirmationAction) {
            Button(role: .confirm) {
                LogFile.write("[screen] Done pressed while selecting")
                selection = nil
            }
        }

        ToolbarItem(placement: .bottomBar) {
            ShareLink(items: chosen.map(\.url)) {
                label("Share", systemImage: "square.and.arrow.up")
            }
            .buttonStyle(LoggedButtonStyle(line: "[screen] Share pressed with \(chosen.count) chosen"))
            .disabled(chosen.isEmpty)
        }

        ToolbarSpacer(isWide ? .fixed : .flexible, placement: .bottomBar)

        ToolbarItem(placement: .bottomBar) {
            Button {
                LogFile.write("[screen] Delete pressed with \(chosen.count) chosen")
                isAskingToDelete = true
            } label: {
                label("Delete", systemImage: "trash")
            }
            .disabled(chosen.isEmpty)
            .confirmDeletion(of: chosen, isPresented: $isAskingToDelete, in: store) {
                selection = nil
            }
        }

        if isWide {
            ToolbarSpacer(.flexible, placement: .bottomBar)
        }
    }

    /// The title that goes with these bars, in Files' words, which are longer
    /// in a wide window.
    static func title(choosing count: Int, isWide: Bool) -> String {
        if count == 0 { return "Select Items" }
        let items = count == 1 ? "1 Item" : "\(count) Items"
        return isWide ? "\(items) Selected" : items
    }

    @ViewBuilder
    private func label(_ title: String, systemImage: String) -> some View {
        if isWide {
            Text(title)
        } else {
            Label(title, systemImage: systemImage)
        }
    }

    private var areAllChosen: Bool {
        !shown.isEmpty && shown.allSatisfy { selection?.contains($0.id) == true }
    }

    /// Only for the albums on the page. What a search hides stays as it is.
    private func chooseAllOrNone() {
        LogFile.write("[screen] \(areAllChosen ? "Deselect All" : "Select All", privacy: .public) pressed")
        let ids = shown.map(\.id)
        if areAllChosen {
            selection?.subtract(ids)
        } else {
            selection?.formUnion(ids)
        }
    }
}
