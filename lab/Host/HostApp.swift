import SwiftUI
import UIKit

// LAB (look-audit, Dec 18, 2026): never merged. The app the UI tests belong to. They drive Albums and Apple's apps by bundle identifier, and open this app with -labScreen for its own pages, which show what UIKit and SwiftUI give by themselves:
// - margins: a large title over gray bars inset by SwiftUI's paddings, and the margins UIKit reports, for the question Albums' CLAUDE.md leaves to the audit, whether Music's 20 pt margin is a system margin.
// - list: a large title over a grouped list, whose cards sit at the system's margin.
// - lines: an album's two lines as Albums' grid draws them, with the Footnote style's three leadings.
// - sheet-<variant>: a sheet like Add Album, with its bar buttons one of four ways, to measure a fix before it goes into Albums.

@main
struct HostApp: App {
    private let screen = UserDefaults.standard.string(forKey: "labScreen") ?? ""

    var body: some Scene {
        WindowGroup {
            if screen == "margins" {
                MarginsPage()
            } else if screen == "lines" {
                LinesPage()
            } else if screen == "list" {
                ListPage()
            } else if screen.hasPrefix("sheet-") {
                SheetPage(variant: String(screen.dropFirst("sheet-".count)))
            } else {
                Text("look-audit")
            }
        }
    }
}

/// Gray bars, each inset by one of SwiftUI's paddings, under a large title, and the margins UIKit reports for the window's root view controller. The tree gives each bar's frame, and the probe's line gives UIKit's numbers.
struct MarginsPage: View {
    @State private var report = "waiting for layout"

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    bar("padding").padding(.horizontal)
                    bar("scenePadding").scenePadding(.horizontal)
                    bar("safeAreaPadding").safeAreaPadding(.horizontal)
                    bar("none")
                    Text(report)
                        .font(.footnote)
                        .accessibilityIdentifier("probe")
                        .padding(.horizontal)
                    MarginProbe(report: $report)
                        .frame(height: 1)
                }
            }
            .navigationTitle("Margins")
        }
    }

    private func bar(_ name: String) -> some View {
        Color.gray
            .frame(height: 24)
            .accessibilityElement()
            .accessibilityLabel(name)
            .accessibilityIdentifier(name)
    }
}

/// An album's two lines under a gray square, as Albums' grid draws them (AlbumGridCell), with the Footnote style's three leadings: Albums' own, which is the standard one, then loose and tight. The tree gives each line's frame, and the picture each baseline, to compare with Music's lines in the owner's screenshot.
struct LinesPage: View {
    var body: some View {
        NavigationStack {
            HStack(alignment: .top, spacing: 12) {
                cell("standard", .footnote)
                cell("loose", .footnote.leading(.loose))
                cell("tight", .footnote.leading(.tight))
            }
            .padding(.horizontal, 20)
            .frame(maxHeight: .infinity, alignment: .top)
            .navigationTitle("Lines")
        }
    }

    private func cell(_ name: String, _ font: Font) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Color.gray
                .aspectRatio(1, contentMode: .fit)
                .accessibilityElement()
                .accessibilityIdentifier("\(name) cover")
            VStack(alignment: .leading, spacing: 0) {
                Text("Title \(name)")
                    .lineLimit(1)
                    .accessibilityIdentifier("\(name) title")
                Text("Artist")
                    .lineLimit(1)
                    .foregroundStyle(.secondary)
                    .accessibilityIdentifier("\(name) artist")
            }
            .font(font)
            .padding(.top, 5)
        }
    }
}

/// A grouped list under a large title, as Settings draws its pages, built from SwiftUI's own List.
struct ListPage: View {
    var body: some View {
        NavigationStack {
            List {
                Section {
                    Text("First row")
                    Text("Second row")
                }
            }
            .navigationTitle("List")
        }
    }
}

/// Reports the window's size, the root view controller's minimum and actual layout margins, its readable content guide and the safe area, once laid out.
struct MarginProbe: UIViewRepresentable {
    @Binding var report: String

    func makeUIView(context: Context) -> ProbeView {
        let view = ProbeView()
        view.onReport = { report = $0 }
        return view
    }

    func updateUIView(_ view: ProbeView, context: Context) {}
}

final class ProbeView: UIView {
    var onReport: ((String) -> Void)?
    private var last = ""

    override func layoutSubviews() {
        super.layoutSubviews()
        guard let window, let root = window.rootViewController else { return }
        let minimum = root.systemMinimumLayoutMargins
        let margins = root.view.directionalLayoutMargins
        let readable = root.view.readableContentGuide.layoutFrame
        let safe = window.safeAreaInsets
        let text = [
            "window \(Self.number(window.bounds.width)) x \(Self.number(window.bounds.height))",
            "root minimum margins leading \(Self.number(minimum.leading)) trailing \(Self.number(minimum.trailing))",
            "root margins leading \(Self.number(margins.leading)) trailing \(Self.number(margins.trailing))",
            "root readable x \(Self.number(readable.minX)) width \(Self.number(readable.width))",
            "safe area left \(Self.number(safe.left)) right \(Self.number(safe.right)) top \(Self.number(safe.top)) bottom \(Self.number(safe.bottom))",
            "size class \(root.traitCollection.horizontalSizeClass == .regular ? "regular" : "compact")",
        ].joined(separator: "; ")
        guard text != last else { return }
        last = text
        DispatchQueue.main.async { [weak self] in self?.onReport?(text) }
    }

    private static func number(_ value: CGFloat) -> String {
        String(format: "%g", Double(value))
    }
}

/// A sheet like Albums' Add Album: a form with the link's field and its footer, an inline title, and two bar buttons. The confirming button is off while the field is empty, as Add is.
struct SheetPage: View {
    let variant: String
    @State private var shown = false
    @State private var text = ""
    @FocusState private var focused: Bool

    var body: some View {
        Text("Sheet: \(variant)")
            .task { shown = true }
            .sheet(isPresented: $shown) {
                NavigationStack {
                    Form {
                        Section {
                            TextField("Link", text: $text, prompt: Text("music.apple.com/…"))
                                .keyboardType(.URL)
                                .textInputAutocapitalization(.never)
                                .autocorrectionDisabled()
                                .focused($focused)
                        } footer: {
                            Text("Paste a link to an album or song. In Apple Music, tap Share, and then tap Copy.")
                        }
                    }
                    .navigationTitle("Add Album")
                    .navigationBarTitleDisplayMode(.inline)
                    .modifier(BarButtons(variant: variant, empty: text.isEmpty))
                    .onAppear { focused = true }
                }
                .presentationDetents([.medium, .large])
            }
    }
}

/// The four ways: Albums' own Cancel and Add; SwiftUI's close and confirm roles with the system's symbols; the same with Add's name on the checkmark; and Cancel and Add as words with the cancel and confirm roles.
struct BarButtons: ViewModifier {
    let variant: String
    let empty: Bool

    func body(content: Content) -> some View {
        switch variant {
        case "close-confirm":
            content.toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(role: .close) {} }
                ToolbarItem(placement: .confirmationAction) { Button(role: .confirm) {}.disabled(empty) }
            }
        case "close-checkmark-add":
            content.toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(role: .close) {} }
                ToolbarItem(placement: .confirmationAction) { Button("Add", systemImage: "checkmark", role: .confirm) {}.disabled(empty) }
            }
        case "cancel-add-roles":
            content.toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel", role: .cancel) {} }
                ToolbarItem(placement: .confirmationAction) { Button("Add", role: .confirm) {}.disabled(empty) }
            }
        default:
            content.toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") {} }
                ToolbarItem(placement: .confirmationAction) { Button("Add") {}.disabled(empty) }
            }
        }
    }
}
