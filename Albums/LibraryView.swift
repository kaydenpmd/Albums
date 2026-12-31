import SwiftUI

/// The two-column album grid, modeled on Apple Music's Library › Albums.
/// Tapping an album opens it in Apple Music; there is no album page.
///
/// Measurements are from iOS 26 and 27.2 screenshots of Music's two-column
/// tiles on a 402 pt iPhone: 20 pt margins, a 12 pt gap between columns,
/// 175 pt tiles with 7 pt continuous corners and no shadow, then title and
/// artist in 13 pt on one line each. The 6 pt above the title, the 3 pt
/// between the title and the artist, and the 20 pt between rows put the
/// lines where they are in the owner's iOS 27.2 screenshot of Music on an
/// iPhone SE, as finding L1 of Albums' look audit of Dec 22, 2026, measured.
/// No system value gives them. Footnote's leadings change only the room
/// between the lines of one Text, and the title and the artist are two.
///
/// At the accessibility text sizes the columns are twice as wide, which makes
/// one on an iPhone, and titles and artists take as many lines as they need.
/// Apple's Human Interface Guidelines, Typography, ask for fewer columns at
/// large text sizes, so that text isn't cut off.
///
/// Chosen, not measured: the adaptive columns' 150 and 240 pt bounds, so a
/// 402 pt iPhone gets two 175 pt columns. A screen too narrow for two of
/// 150 pt has two that share its width, as an iPhone SE's 320 pt with Display
/// Zoom on does. Estimated: the grid's 4 pt at the top and 24 pt at the
/// bottom, and the 3 pt between a title and its explicit badge. No system
/// value exists for any of them.
struct LibraryView: View {
    @Environment(AlbumStore.self) private var store
    @Environment(\.openURL) private var openURL
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.horizontalSizeClass) private var widthClass
    @Environment(\.verticalSizeClass) private var heightClass
    @Environment(\.displayScale) private var displayScale
    @AppStorage("librarySort") private var sort: LibrarySort = .recentlyAdded
    @State private var searchText = ""
    @FocusState private var isSearchFocused: Bool
    @State private var isAddingAlbum = false
    @State private var albumPendingDeletion: Album?
    /// The IDs of the chosen albums while the library selects, or nil while it
    /// doesn't. An album that a search hides stays chosen.
    @State private var selection: Set<Album.ID>?
    @State private var isAskingToDeleteChosen = false
    /// What a drop couldn't add, for the alert that says so.
    @State private var dropProblem = ""
    @State private var isShowingDropProblem = false
    /// Whether the App Analytics page has its answer. Until then the page is
    /// over the library, and the menu bar's commands are off.
    @State private var isAnalyticsAnswered = LogSharing.answer != nil
    /// The width the columns share, up to the 312 pt of two that are 150 pt
    /// wide and the gap between them. A wider screen has the usual columns.
    @State private var columnRoom: CGFloat = 312

    private var columns: [GridItem] {
        let isLarge = typeSize.isAccessibilitySize
        let minimum = isLarge ? min(300, columnRoom) : ((columnRoom - 12) / 2).rounded(.down)
        return [GridItem(.adaptive(minimum: minimum, maximum: isLarge ? 480 : 240), spacing: 12, alignment: .top)]
    }

    /// Whether the library is in a wide window on an iPad. A large iPhone on
    /// its side is as wide, but keeps the iPhone's bars.
    private var isWide: Bool {
        widthClass == .regular && heightClass == .regular
    }

    /// The pixels a cover is loaded at, for the grid and for the card above an
    /// album's menu. At the accessibility text sizes a column is up to 480 pt
    /// wide in a wide window and about 350 pt on an iPhone.
    private var coverPixelSize: Int {
        typeSize.isAccessibilitySize ? Int((widthClass == .regular ? 480 : 350) * displayScale) : 600
    }

    var body: some View {
        // The albums are filtered and sorted once, for the grid, the empty
        // state, the bars and the log.
        let albums = visibleAlbums
        let chosen = chosenAlbums
        NavigationStack {
            ScrollView {
                if showsSharingNotice {
                    SharingUnavailableNotice()
                        .padding(.horizontal, 20)
                        .padding(.bottom, 12)
                }
                LazyVGrid(columns: columns, alignment: .leading, spacing: 20) {
                    ForEach(albums) { album in
                        AlbumGridItem(
                            album: album,
                            coverPixelSize: coverPixelSize,
                            isChosen: selection?.contains(album.id),
                            choose: { choose(album) },
                            open: { openAlbum(album) },
                            delete: { albumPendingDeletion = album },
                            dragged: { albumsDragged(from: album) }
                        )
                        .confirmDeletion(of: [album], isPresented: isAsking(about: album), in: store)
                    }
                }
                // For `PlaceKeeping`, which scrolls to an album.
                .scrollTargetLayout()
                .padding(.horizontal, 20)
                .padding(.top, 4)
                .padding(.bottom, 24)
            }
            .modifier(PlaceKeeping(albums: albums))
            // The page's width less the grid's 20 pt margins. A page that isn't
            // laid out yet has no width.
            .onGeometryChange(for: CGFloat.self) { min($0.size.width - 40, 312) } action: { room in
                if room > 0 { columnRoom = room }
            }
            // No title but Select's, since Dec 30, 2026, when the owner had the
            // app's name taken out of all three apps. Apple's Toolbars page
            // says not to title a window with the app's name, and that the
            // title area can stay empty. Inline, so that nothing stays empty
            // between the buttons and the search field.
            .navigationTitle(selection == nil ? "" : SelectingToolbar.title(choosing: chosen.count, isWide: isWide))
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $searchText, placement: searchPlacement, prompt: "Find in Albums")
            .searchFocused($isSearchFocused)
            .focusedSceneValue(\.isAddingAlbum, isAddingAlbum || selection != nil || !isAnalyticsAnswered ? nil : $isAddingAlbum)
            .focusedSceneValue(\.isSearchFocused, isAddingAlbum || !isAnalyticsAnswered ? nil : $isSearchFocused)
            .task {
                await LogSharing.answered()
                isAnalyticsAnswered = true
            }
            .refreshable {
                LogFile.write("[screen] pulled to refresh")
                store.reload()
                await store.resolvePendingAlbums()
            }
            .toolbar {
                if selection == nil {
                    toolbarContent
                } else {
                    SelectingToolbar(
                        shown: albums,
                        chosen: chosen,
                        isWide: isWide,
                        selection: $selection,
                        isAskingToDelete: $isAskingToDeleteChosen,
                        store: store
                    )
                }
            }
            .overlay { emptyState(showing: albums) }
            // After the overlay, so that an empty library takes a drop too.
            .onDrop(of: AlbumDrop.types, delegate: AlbumDrop(store: store) { problem in
                dropProblem = problem
                isShowingDropProblem = true
            })
            // The share extension's title for the same thing.
            .alert("Couldn’t Add to Albums", isPresented: $isShowingDropProblem) {
            } message: {
                Text(dropProblem)
            }
            .sheet(isPresented: $isAddingAlbum) {
                AddAlbumView()
                    .environment(store)
            }
            // An empty library has nothing to select. The last album can go
            // through its own menu too.
            .onChange(of: store.albums.isEmpty) { _, isEmpty in
                if isEmpty { selection = nil }
            }
            // Every line goes in the log file when the screen appears, and
            // each line again whenever it changes.
            .onChange(of: recorded(showing: albums, chosen: chosen), initial: true) { old, new in
                LogFile.writeChanges(from: old, to: new)
            }
        }
    }

    /// In the drawer under the title, where Music keeps "Find in Albums" on an
    /// iPhone, upright and on its side (`UINavigationItem.SearchBarPlacement.stacked`
    /// in iOS 26.1). iOS 26's default there is a bar at the bottom. In a wide
    /// window on an iPad it's in the bar, as Apple's Human Interface
    /// Guidelines, Search fields, ask.
    private var searchPlacement: SearchFieldPlacement {
        isWide ? .toolbar : .navigationBarDrawer(displayMode: .automatic)
    }

    /// What the screen shows and what was asked of it, one line each, for
    /// the log file.
    private func recorded(showing albums: [Album], chosen: [Album]) -> [LogMessage] {
        [
            "Albums = \(store.albums.count)",
            "Waiting for details = \(store.albums.count(where: \.isPending))",
            "Shown = \(albums.count)",
            "Sort = \(sort.label, privacy: .public)",
            "Search = \(searchText)",
            "Search field = \(isSearchFocused ? "typing" : "", privacy: .public)",
            "App Group notice = \(showsSharingNotice ? "True" : "False", privacy: .public)",
            "Add Album = \(isAddingAlbum ? "True" : "False", privacy: .public)",
            "Selecting = \(selection == nil ? "False" : "True", privacy: .public)",
            "Chosen = \(chosen.count)",
            isAskingToDeleteChosen
                ? "Delete question = the chosen albums"
                : "Delete question = \(albumPendingDeletion?.logName ?? "")",
            "Drop problem = \(isShowingDropProblem ? dropProblem : "")",
        ]
    }

    /// The notice shows when this install has no App Group, except in the listing's pictures (DemoLibrary.isOn).
    private var showsSharingNotice: Bool {
        !AppGroup.isShared && !DemoLibrary.isOn
    }

    /// Opens the album's link, which iOS hands to Apple Music.
    private func openAlbum(_ album: Album) {
        openURL(album.url) { accepted in
            LogFile.write("[screen] \(accepted ? "opened" : "couldn't open", privacy: .public) \(album.logName) in Apple Music")
        }
    }

    /// Whether the question before a delete is about this one album.
    private func isAsking(about album: Album) -> Binding<Bool> {
        Binding {
            albumPendingDeletion?.id == album.id
        } set: { isAsking in
            if !isAsking { albumPendingDeletion = nil }
        }
    }

    /// The chosen albums, in the grid's order.
    private var chosenAlbums: [Album] {
        guard let selection else { return [] }
        return sort.sorted(store.albums.filter { selection.contains($0.id) })
    }

    /// Every chosen album when `album` is one of them, and else `album` alone.
    /// It comes first, because its cover is the one under the finger.
    private func albumsDragged(from album: Album) -> [Album] {
        guard selection?.contains(album.id) == true else { return [album] }
        return [album] + chosenAlbums.filter { $0.id != album.id }
    }

    /// Chooses an album, or leaves it out again.
    private func choose(_ album: Album) {
        selection?.formSymmetricDifference([album.id])
        LogFile.write("[screen] \(selection?.contains(album.id) == true ? "chose" : "left out", privacy: .public) \(album.logName)")
    }

    /// The search text as searched: a lone space searches for nothing.
    private var searchQuery: String {
        searchText.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var visibleAlbums: [Album] {
        var albums = store.albums
        let query = searchQuery
        if !query.isEmpty {
            albums = albums.filter {
                $0.title.localizedStandardContains(query) || $0.artist.localizedStandardContains(query)
            }
        }
        return sort.sorted(albums)
    }

    // "…" for selecting, first as in Files' menu, and sorting, as Music has it,
    // then Add, which Music doesn't need. Music's filter button is left out,
    // because Albums is just the one list. On iOS 26 the two share one glass
    // capsule.
    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        ToolbarItemGroup(placement: .topBarTrailing) {
            Menu {
                Button("Select", systemImage: "checkmark.circle") {
                    LogFile.write("[screen] Select chosen in the menu")
                    selection = []
                }
                .disabled(store.albums.isEmpty)

                Picker("Sort By", selection: $sort) {
                    ForEach(LibrarySort.allCases) { option in
                        Text(option.label).tag(option)
                    }
                }
                .pickerStyle(.inline)
            } label: {
                Label("More", systemImage: "ellipsis")
            }

            Button {
                isAddingAlbum = true
            } label: {
                Label("Add Album", systemImage: "plus")
            }
        }
    }

    @ViewBuilder
    private func emptyState(showing albums: [Album]) -> some View {
        if store.albums.isEmpty {
            ContentUnavailableView {
                Label("No Albums", systemImage: "square.stack")
            } description: {
                Text("In Apple Music, tap Share on an album, and then tap Albums. To paste a link instead, tap Add Album.")
            } actions: {
                Button {
                    isAddingAlbum = true
                } label: {
                    Text("Add Album").prominentWords()
                }
                .buttonStyle(.borderedProminent)
            }
        } else if albums.isEmpty {
            // Only a search can hide every album.
            ContentUnavailableView.search(text: searchQuery)
        }
    }
}

/// Keeps the same album in the middle of the screen when the page's width
/// changes, as it does when an iPhone turns, and the grid gets more or fewer
/// columns. Back at its old width, the page is where it was, to the point.
/// Photos does both (iOS 27.2, on an iPhone SE and an iPhone 18 Pro Max in the
/// simulator). A SwiftUI scroll view keeps its distance from the top, where
/// other albums are by then.
private struct PlaceKeeping: ViewModifier {
    /// In the grid's order.
    let albums: [Album]
    @State private var position = ScrollPosition(idType: Album.ID.self)
    /// Where the page was before its width changed, until it scrolls.
    @State private var kept: Kept?

    private struct Kept {
        let album: Album.ID
        let width, top: CGFloat
        /// When the width last changed. A turn changes it up to three times.
        var changed = ContinuousClock.now
    }

    private struct Place: Equatable {
        /// `half` is half of what the bars leave of the screen's height.
        let width, top, half, height: CGFloat

        init(_ geometry: ScrollGeometry) {
            width = geometry.containerSize.width
            top = geometry.contentOffset.y + geometry.contentInsets.top
            half = geometry.containerSize.height / 2
            height = geometry.contentSize.height
        }
    }

    func body(content: Content) -> some View {
        content
            .scrollPosition($position)
            .onScrollGeometryChange(for: Place.self, of: Place.init) { old, new in
                if new.width != old.width {
                    keepPlace(from: old, at: new.width)
                } else if new.top != old.top, let kept, kept.changed.duration(to: .now) > .seconds(1) {
                    // A turn's own moves are over 0.2 seconds after it, so this
                    // is a scroll. `onScrollPhaseChange` doesn't hear of a tap
                    // on the status bar.
                    self.kept = nil
                }
            }
    }

    private func keepPlace(from old: Place, at width: CGFloat) {
        guard var kept = kept ?? whatToKeep(of: old) else { return }
        kept.changed = .now
        self.kept = kept
        if width == kept.width {
            position.scrollTo(y: kept.top)
        } else {
            position.scrollTo(id: kept.album, anchor: .center)
        }
        LogFile.write("[screen] the page is \(Int(width)) pt wide in place of \(Int(old.width))")
    }

    /// Nothing for a page less than half a screen from its top. iOS brings it
    /// back to within 30 points by itself, and a scroll from here would hide
    /// the search field. The rows are about as tall as each other, so the album
    /// in the middle of the screen is as far along the library as the screen's
    /// middle is down the page.
    private func whatToKeep(of place: Place) -> Kept? {
        guard place.top > place.half, place.height > 0, !albums.isEmpty else { return nil }
        let album = albums[min(Int((place.top + place.half) / place.height * CGFloat(albums.count)), albums.count - 1)]
        LogFile.write("[screen] \(album.logName) stays in the middle of the page")
        return Kept(album: album.id, width: place.width, top: place.top)
    }
}

/// Shown when this install has no App Group, so the share extension and the app
/// each have a library of their own. Without it, albums shared from Apple Music
/// would seem to vanish. Its 12 pt padding and 12 pt corners are estimates
/// with no reference, and no system value exists for them.
private struct SharingUnavailableNotice: View {
    var body: some View {
        Label {
            Text("This copy of Albums has no App Group, so it can’t add albums you share from Apple Music. Reinstall Albums with an app that supports App Groups, such as AltStore or SideStore. Pasted links still work.")
        } icon: {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(.yellow)
        }
        .font(.footnote)
        .foregroundStyle(.secondary)
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemBackground), in: .rect(cornerRadius: 12, style: .continuous))
    }
}

/// One grid item: artwork, then title and artist on a single line each, or on
/// as many as they need at the accessibility text sizes. The outer stack's 6 pt
/// above the title and the inner stack's 3 pt between the title and the artist
/// are measured, as `LibraryView`'s comment says.
///
/// While the library selects, a chosen album has Files' look: a gray frame
/// around the cover and gray behind the title. The frame's 4 pt, the title's
/// 3 pt corners and both grays were measured in Files on an iPhone SE with iOS
/// 27.2. The frame's corners go around the cover's 7 pt ones, and the gray
/// behind the title starts where the frame does.
///
/// Under an iPad's pointer the cover has the system's lift effect, as an app's
/// icon does on the Home Screen. Apple's Human Interface Guidelines, Pointing
/// devices, give that effect to small things with a background of their own.
struct AlbumGridCell: View {
    let album: Album
    let coverPixelSize: Int
    /// Whether the album is chosen while the library selects, or nil while it doesn't.
    var isChosen: Bool? = nil
    /// Told whether the cover shows, for the listing's pictures only (ArtworkView).
    var coverShown: ((Bool) -> Void)? = nil

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            ArtworkView(album: album, pixelSize: coverPixelSize, cornerRadius: 7, coverShown: coverShown)
                .overlay(alignment: .bottom) {
                    if let isChosen {
                        ChoiceMark(isChosen: isChosen)
                    }
                }
                .contentShape(.hoverEffect, .rect(cornerRadius: 7, style: .continuous))
                .hoverEffect(.lift)
                .background {
                    if isChosen == true {
                        RoundedRectangle(cornerRadius: 11, style: .continuous)
                            .fill(Color(.secondarySystemFill))
                            .padding(-4)
                    }
                }

            VStack(alignment: .leading, spacing: 3) {
                title
                    .foregroundStyle(album.isPending ? .secondary : .primary)
                    .background {
                        if isChosen == true {
                            RoundedRectangle(cornerRadius: 3, style: .continuous)
                                .fill(Color(.systemGray4))
                                .padding(.horizontal, -4)
                        }
                    }

                Text(album.displayArtist)
                    .lineLimit(typeSize.isAccessibilitySize ? nil : 1)
                    .foregroundStyle(.secondary)
            }
            .font(.footnote)
        }
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }

    /// On one line the E stays in view when the title is cut off. On several
    /// it's after the title's last word.
    @ViewBuilder
    private var title: some View {
        if typeSize.isAccessibilitySize {
            album.titleWithBadge
                .imageScale(.small)
        } else {
            HStack(spacing: 3) {
                Text(album.displayTitle)
                    .lineLimit(1)
                if album.isExplicit {
                    ExplicitBadge()
                }
            }
        }
    }
}
