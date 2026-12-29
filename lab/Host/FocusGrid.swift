import SwiftUI
import UIKit

// LAB (albums-lab, Dec 29, 2026): never merged. With -grid KIND, a grid like the library's, built in different ways, to find out which one an iPad's arrow keys can move through.
// z a collection view, as Music has. a Albums' item of 2fb4d3e. b the same, taking the keys itself. e as b without a focus group. f as b, moving the focus itself. c SwiftUI's focusable cell. d a focusable cover inside a hosted cell. g as c, moving the focus itself.

enum GridLog {
    private static let url = URL.documentsDirectory.appending(path: "grid.log")
    static func write(_ line: String) {
        let text = Date.now.formatted(Date.ISO8601FormatStyle(includingFractionalSeconds: true)) + " " + line + "\n"
        guard let handle = try? FileHandle(forWritingTo: url) else { try? text.write(to: url, atomically: true, encoding: .utf8); return }
        _ = try? handle.seekToEnd(); try? handle.write(contentsOf: Data(text.utf8)); try? handle.close()
    }
}

struct FocusGrid: View {
    let kind: String
    @State private var search = ""
    @FocusState private var keyboard: Int?
    private let columns = [GridItem(.adaptive(minimum: 150), spacing: 20)]

    var body: some View {
        NavigationStack {
            Group {
                if kind == "z" {
                    CollectionGrid().ignoresSafeArea()
                } else {
                    ScrollViewReader { reader in
                        ScrollView {
                            LazyVGrid(columns: columns, spacing: 20) {
                                ForEach(0..<80, id: \.self) { number in item(number, reader) }
                            }
                            .padding(.horizontal, 20)
                        }
                    }
                }
            }
            .navigationTitle("Grid \(kind)")
            .searchable(text: $search)
            .toolbar { Button("More", systemImage: "ellipsis") {} }
        }
        .onChange(of: keyboard) { GridLog.write("\(kind) SwiftUI's keyboard is on \(keyboard.map(String.init) ?? "nothing")") }
        .onReceive(NotificationCenter.default.publisher(for: UIFocusSystem.didUpdateNotification)) { note in
            let context = note.userInfo?[UIFocusSystem.focusUpdateContextUserInfoKey] as? UIFocusUpdateContext
            GridLog.write("\(kind) focus went from \(name(context?.previouslyFocusedItem)) to \(name(context?.nextFocusedItem))")
            Task {
                try? await Task.sleep(for: .milliseconds(300))
                FirstResponder.found = nil
                UIApplication.shared.sendAction(#selector(UIResponder.labIsFirst), to: nil, from: nil, for: nil)
                GridLog.write("\(kind) first responder: \(FirstResponder.found.map { String(describing: type(of: $0)).prefix(70).description } ?? "none")")
            }
        }
        .onAppear { GridLog.write("==== \(kind)") }
    }

    private func name(_ item: (any UIFocusItem)?) -> String {
        guard let item else { return "nothing" }
        return (item as? KitItemView).map { "KitItemView \($0.number)" } ?? String(describing: type(of: item)).prefix(70).description
    }

    @ViewBuilder
    private func item(_ number: Int, _ reader: ScrollViewProxy) -> some View {
        switch kind {
        case "c", "g":
            Cell(number: number)
                .contentShape(.rect(cornerRadius: 7))
                .focusable()
                .focused($keyboard, equals: number)
                .onKeyPress(.return) { GridLog.write("\(kind) Return on \(number)"); return .handled }
                .onKeyPress(keys: [.upArrow, .downArrow, .leftArrow, .rightArrow], phases: [.down, .repeat]) { key in
                    GridLog.write("\(kind) SwiftUI got an arrow on \(number)")
                    guard kind == "g" else { return .ignored }
                    let next = number + (key.key == .upArrow ? -4 : key.key == .downArrow ? 4 : key.key == .leftArrow ? -1 : 1)
                    guard (0..<80).contains(next) else { return .handled }
                    reader.scrollTo(next); keyboard = next
                    return .handled
                }
        case "d":
            KitItem(number: number, kind: kind)
        default:
            KitItem(number: number, kind: kind)
        }
    }
}

enum FirstResponder { static weak var found: UIResponder? }
extension UIResponder {
    @objc func labIsFirst() { FirstResponder.found = self }
}

struct Cell: View {
    let number: Int
    var isFocusable = false

    var body: some View {
        VStack(alignment: .leading) {
            RoundedRectangle(cornerRadius: 7).fill(Color(hue: Double(number % 17) / 17, saturation: 0.6, brightness: 0.5)).aspectRatio(1, contentMode: .fit)
                .contentShape(.rect(cornerRadius: 7))
                .focusable(isFocusable)
                .onKeyPress(.return) { GridLog.write("Return in cell \(number)"); return .handled }
            Text("Album \(number)")
            Text("Artist").foregroundStyle(.secondary)
        }
        .font(.footnote)
    }
}

/// Albums' item: a controller whose view holds the SwiftUI cell.
struct KitItem: UIViewControllerRepresentable {
    let number: Int
    let kind: String

    func makeUIViewController(context: Context) -> KitItemController { KitItemController(number: number, kind: kind) }
    func updateUIViewController(_ controller: KitItemController, context: Context) {}
    func sizeThatFits(_ proposal: ProposedViewSize, uiViewController controller: KitItemController, context: Context) -> CGSize? {
        guard let width = proposal.width, width.isFinite, width > 0 else { return nil }
        return CGSize(width: width, height: controller.host.sizeThatFits(in: CGSize(width: width, height: .greatestFiniteMagnitude)).height)
    }
}

final class KitItemController: UIViewController {
    let number: Int
    let kind: String
    lazy var host: UIHostingController<Cell> = {
        let host = UIHostingController(rootView: Cell(number: number, isFocusable: kind == "d"))
        host.safeAreaRegions = []; host.view.backgroundColor = .clear
        return host
    }()

    init(number: Int, kind: String) { self.number = number; self.kind = kind; super.init(nibName: nil, bundle: nil) }
    required init?(coder: NSCoder) { fatalError() }

    override func loadView() { view = KitItemView(number: number, kind: kind) }

    override func viewDidLoad() {
        super.viewDidLoad()
        addChild(host)
        host.view.frame = view.bounds; host.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(host.view); host.didMove(toParent: self)
        view.addInteraction(UIContextMenuInteraction(delegate: self))
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        view.focusEffect = UIFocusHaloEffect(roundedRect: CGRect(x: 0, y: 0, width: view.bounds.width, height: view.bounds.width), cornerRadius: 7, curve: .continuous)
    }
}

extension KitItemController: UIContextMenuInteractionDelegate {
    func contextMenuInteraction(_ interaction: UIContextMenuInteraction, configurationForMenuAtLocation location: CGPoint) -> UIContextMenuConfiguration? { nil }
}

final class KitItemView: UIView {
    let number: Int
    let kind: String

    init(number: Int, kind: String) {
        self.number = number; self.kind = kind
        super.init(frame: .zero)
        if kind != "e" { focusGroupIdentifier = "albums" }
    }
    required init?(coder: NSCoder) { fatalError() }

    override var canBecomeFocused: Bool { kind != "d" }
    override var canBecomeFirstResponder: Bool { ["b", "e", "f"].contains(kind) }

    override func pressesBegan(_ presses: Set<UIPress>, with event: UIPressesEvent?) {
        let code = presses.first?.key?.keyCode
        GridLog.write("\(kind) key \(code.map { String($0.rawValue) } ?? "?") on \(number)")
        guard kind == "f", let step = [.keyboardLeftArrow: CGVector(dx: -1, dy: 0), .keyboardRightArrow: CGVector(dx: 1, dy: 0), .keyboardUpArrow: CGVector(dx: 0, dy: -1), .keyboardDownArrow: CGVector(dx: 0, dy: 1)][code ?? .keyboardErrorUndefined] else {
            return super.pressesBegan(presses, with: event)
        }
        move(step)
    }

    private func move(_ step: CGVector) {
        var parent = superview
        while let view = parent, !(view is UIScrollView) { parent = view.superview }
        guard let scroll = parent as? UIScrollView else { return GridLog.write("f no scroll view") }
        let here = convert(bounds, to: scroll)
        let target = CGPoint(x: here.midX + step.dx * (here.width + 20), y: here.midY + step.dy * (here.height + 20))
        scroll.scrollRectToVisible(CGRect(x: target.x - here.width / 2, y: target.y - here.height / 2, width: here.width, height: here.height), animated: false)
        scroll.layoutIfNeeded()
        var all: [KitItemView] = []
        func walk(_ view: UIView) { if let item = view as? KitItemView { all.append(item) } else { view.subviews.forEach(walk) } }
        walk(scroll)
        guard let next = all.first(where: { $0.convert($0.bounds, to: scroll).contains(target) }) else { return GridLog.write("f nothing at \(target)") }
        UIFocusSystem.focusSystem(for: self)?.requestFocusUpdate(to: next)
        UIFocusSystem.focusSystem(for: self)?.updateFocusIfNeeded()
    }
}

/// The way Music builds its grid, to see what the system does with it.
struct CollectionGrid: UIViewRepresentable {
    func makeCoordinator() -> Coordinator { Coordinator() }
    func makeUIView(context: Context) -> UICollectionView {
        let layout = UICollectionViewFlowLayout()
        layout.itemSize = CGSize(width: 170, height: 210); layout.sectionInset = UIEdgeInsets(top: 10, left: 20, bottom: 10, right: 20); layout.minimumLineSpacing = 20
        let view = UICollectionView(frame: .zero, collectionViewLayout: layout)
        view.register(UICollectionViewCell.self, forCellWithReuseIdentifier: "cell")
        view.dataSource = context.coordinator; view.delegate = context.coordinator
        view.allowsFocus = true; view.remembersLastFocusedIndexPath = true; view.backgroundColor = .black
        return view
    }
    func updateUIView(_ view: UICollectionView, context: Context) {}

    final class Coordinator: NSObject, UICollectionViewDataSource, UICollectionViewDelegate {
        func collectionView(_ view: UICollectionView, numberOfItemsInSection section: Int) -> Int { 80 }
        func collectionView(_ view: UICollectionView, cellForItemAt path: IndexPath) -> UICollectionViewCell {
            let cell = view.dequeueReusableCell(withReuseIdentifier: "cell", for: path)
            cell.contentConfiguration = UIHostingConfiguration { Cell(number: path.item) }.margins(.all, 0)
            cell.focusEffect = UIFocusHaloEffect(roundedRect: CGRect(x: 0, y: 0, width: 170, height: 170), cornerRadius: 7, curve: .continuous)
            return cell
        }
        func collectionView(_ view: UICollectionView, didUpdateFocusIn context: UICollectionViewFocusUpdateContext, with coordinator: UIFocusAnimationCoordinator) {
            GridLog.write("z the keyboard is on \(context.nextFocusedIndexPath.map { String($0.item) } ?? "nothing")")
        }
        func collectionView(_ view: UICollectionView, didSelectItemAt path: IndexPath) { GridLog.write("z Return or a tap on \(path.item)") }
        func collectionView(_ view: UICollectionView, performPrimaryActionForItemAt path: IndexPath) { GridLog.write("z primary action on \(path.item)") }
    }
}
