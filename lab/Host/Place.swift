import SwiftUI

// LAB (albums-lab, Dec 30, 2026): never merged. With -place KIND, a page built like the library, and one way to keep the same album in the middle when the phone turns. grid.log gets each change of the page's place and phase.
// n nothing. r a ScrollViewReader that scrolls to the album when the width changes, as fd1d32d does. h the same, and again after any other change until the next scroll. i SwiftUI's scrollPosition(id:anchor:). p a ScrollPosition that gets the album once, at the first change. q the same, at each change of the width. y as q, and back at the width it came from the page goes to its old offset. t as y, with the bar's height added. f no album: the middle stays as far down the page as it was, in parts of the page's height, until the next scroll. e as f, without the bar's height.

private let count = 42

private struct Place: Equatable {
    let width, height, offset, inset, content: CGFloat

    init(_ geometry: ScrollGeometry) {
        width = geometry.containerSize.width; height = geometry.containerSize.height
        offset = geometry.contentOffset.y; inset = geometry.contentInsets.top; content = geometry.contentSize.height
    }

    var top: CGFloat { offset + inset }
    /// How far down the page the middle of the screen is, in parts of the page's height.
    var middle: CGFloat { (top + height / 2) / content }
    var album: Int { min(max(Int(middle * CGFloat(count)), 0), count - 1) }
}

struct PlacePage: View {
    let kind: String
    @State private var search = ""

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 150, maximum: 240), spacing: 12, alignment: .top)], alignment: .leading, spacing: 20) {
                    ForEach(0..<count, id: \.self) { KitItem(number: $0, kind: "b") }
                }
                .scrollTargetLayout(isEnabled: "ipqyt".contains(kind))
                .padding(.horizontal, 20)
                .padding(.top, 4)
                .padding(.bottom, 24)
            }
            .modifier(Keeping(kind: kind))
            .onScrollPhaseChange { old, new in GridLog.write("\(kind) phase \(old) to \(new)") }
            .onScrollGeometryChange(for: String.self) { geometry in
                let place = Place(geometry), insets = geometry.contentInsets
                return "place width \(Int(place.width)) height \(Int(place.height)) offset \(Int(place.offset)) content \(Int(place.content)) insets \(Int(insets.top)) \(Int(insets.leading)) \(Int(insets.bottom)) \(Int(insets.trailing)) visible \(Int(geometry.visibleRect.minY)) \(Int(geometry.visibleRect.height)) bounds \(Int(geometry.bounds.minY)) \(Int(geometry.bounds.height)) middle album \(place.album)"
            } action: { _, new in
                GridLog.write("\(kind) \(new)")
            }
            .navigationTitle("Albums")
            .searchable(text: $search, placement: .navigationBarDrawer(displayMode: .automatic), prompt: "Find in Albums")
            .toolbar {
                ToolbarItemGroup(placement: .topBarTrailing) {
                    Button("More", systemImage: "ellipsis") {}
                    Button("Add Album", systemImage: "plus") {}
                }
            }
        }
        .onAppear { GridLog.write("==== place \(kind)") }
    }
}

private struct Keeping: ViewModifier {
    let kind: String

    func body(content: Content) -> some View {
        switch kind {
        case "r", "h": content.modifier(ByReader(holds: kind == "h"))
        case "i": content.modifier(ByID())
        case "p", "q", "y", "t": content.modifier(ByPosition(kind: kind))
        case "f", "e": content.modifier(ByPart(addsBar: kind == "f"))
        default: content
        }
    }
}

private struct ByReader: ViewModifier {
    let holds: Bool
    @State private var kept: Int?

    func body(content: Content) -> some View {
        ScrollViewReader { reader in
            content
                .onScrollPhaseChange { _, phase in
                    if phase.isScrolling { kept = nil }
                }
                .onScrollGeometryChange(for: Place.self, of: Place.init) { old, new in
                    if new.width != old.width, old.top > 0, kept == nil { kept = old.album; GridLog.write("keeps \(old.album)") }
                    guard let kept, holds || new.width != old.width else { return }
                    reader.scrollTo(kept, anchor: .center)
                }
        }
    }
}

private struct ByID: ViewModifier {
    @State private var middle: Int?

    func body(content: Content) -> some View {
        content
            .scrollPosition(id: $middle, anchor: .center)
            .onChange(of: middle) { GridLog.write("the id is \(middle.map(String.init) ?? "nothing")") }
    }
}

private struct ByPosition: ViewModifier {
    let kind: String
    @State private var position = ScrollPosition(idType: Int.self)
    @State private var kept: (album: Int, width: CGFloat, y: CGFloat)?

    func body(content: Content) -> some View {
        content
            .scrollPosition($position)
            .onScrollPhaseChange { _, phase in
                if phase.isScrolling { kept = nil }
            }
            .onScrollGeometryChange(for: Place.self, of: Place.init) { old, new in
                guard new.width != old.width else { return }
                let isFirst = kept == nil
                if isFirst, old.top > 0 { kept = (old.album, old.width, kind == "t" ? old.top : old.offset); GridLog.write("keeps \(old.album) at \(Int(old.offset))") }
                guard let kept, isFirst || kind != "p" else { return }
                if "yt".contains(kind), new.width == kept.width {
                    position.scrollTo(y: kept.y)
                } else {
                    position.scrollTo(id: kept.album, anchor: .center)
                }
            }
    }
}

private struct ByPart: ViewModifier {
    let addsBar: Bool
    @State private var position = ScrollPosition(idType: Int.self)
    @State private var kept: CGFloat?

    func body(content: Content) -> some View {
        content
            .scrollPosition($position)
            .onScrollPhaseChange { _, phase in
                if phase.isScrolling { kept = nil }
            }
            .onScrollGeometryChange(for: Place.self, of: Place.init) { old, new in
                if new.width != old.width, old.top > 0, kept == nil { kept = old.middle; GridLog.write("keeps \(old.middle)") }
                guard let kept, new.width != old.width || new.height != old.height || new.content != old.content || new.inset != old.inset else { return }
                position.scrollTo(y: kept * new.content - new.height / 2 - (addsBar ? 0 : new.inset))
            }
    }
}
