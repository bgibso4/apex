import Core
import SwiftUI

/// The app's sheet: the system's, with its grabber and the dimmed screen behind, holding its first page
/// (`SheetPage`: a glass close button at the top left, the title centred and one line under it). Swiping down or
/// tapping outside closes it, as the system does. Its fill is the demos' own, solid, and never the system's glass:
/// the page does not read through it (Ben, 2026-11-30: design/README.md, "Decided by Ben"), and its edge is the demos'
/// rim, 1 pt of white at 12% (`border:1px solid rgba(255,255,255,0.12)`), following the sheet's corners. Every sheet
/// can be pulled up to the large height and back, as the system's own sheets are (Ben, 2026-12-07, with a recording of
/// another app's: "this one is always able to be pulled up").
/// Design: APEX README, Actions › Sheets.
struct SheetFrame<Content: View, Trailing: View>: View {
    enum Height {
        /// The large sheet, which stops under the status bar.
        case large
        /// Opens and rests as tall as what it holds, so all of it shows, or at the large height when it holds more
        /// (`ShortSheet.rest(full:)`).
        case content
    }

    /// The first page's title, line, ✓ and top-right button (`SheetPage`).
    let title: String?
    let line: String?
    var height = Height.large
    var done: (() -> Void)?
    var canBeDone = true
    let trailing: Trailing?
    let content: Content

    /// The height of the page's header and of its content, once laid out. Only a sheet as tall as its content asks.
    @State private var headerHeight: CGFloat?
    @State private var contentHeight: CGFloat?
    /// The keyboard's bar's height while a field in the sheet types, 0 otherwise.
    @State private var barHeight: CGFloat = 0
    /// The large height, measured as the sheet first lays out there, before its content has been measured.
    @State private var fullHeight: CGFloat?
    /// Pulled up to the large height from where it rests.
    @State private var isPulledUp = false

    /// Instance constants: a generic type cannot hold static ones.
    private let rimWidth: CGFloat = 1

    init(
        title: String?,
        line: String?,
        height: Height = .large,
        done: (() -> Void)? = nil,
        canBeDone: Bool = true,
        @ViewBuilder trailing: () -> Trailing,
        @ViewBuilder content: () -> Content
    ) {
        self.title = title
        self.line = line
        self.height = height
        self.done = done
        self.canBeDone = canBeDone
        self.trailing = trailing()
        self.content = content()
    }

    var body: some View {
        // A navigation container with no bar: a sheet's second page is pushed in it, so a sheet never opens on a
        // sheet (Ben, 2026-12-03).
        NavigationStack {
            SheetPage(
                title: title,
                line: line,
                done: done,
                canBeDone: canBeDone,
                trailing: trailing,
                headerHeight: $headerHeight,
                contentHeight: $contentHeight,
                barHeight: $barHeight,
                content: content
            )
            .toolbar(.hidden, for: .navigationBar)
            .containerBackground(.clear, for: .navigation)
        }
        .presentationDetents(detents, selection: detent)
        // A short sheet first lays out at the large height, until its content has been measured: that first height
        // is the full one (a large sheet needs none).
        .onGeometryChange(for: CGFloat.self, of: \.size.height) { laidOut in
            if height == .content, fullHeight == nil, laidOut > 0 { fullHeight = laidOut }
        }
        .presentationBackground {
            Tokens.Color.sheet
                .overlay { ContainerRelativeShape().strokeBorder(Tokens.Color.sheetRim, lineWidth: rimWidth) }
        }
        .presentationDragIndicator(.visible)
    }

    /// Where the sheet rests. A large sheet rests at the large height.
    private var rest: PresentationDetent {
        switch height {
        case .large: return .large
        // Until the content and the full height have been measured, the large height.
        case .content:
            // While a field types, the keyboard's bar is inset at the foot of the sheet's scroll view, so a sheet that
            // fits grows by it: without that, Add link's field was scrolled up under the header to keep its 24 pt
            // above the bar (issue 357, Ben's phone). `ShortSheet` holds the sum and the rule.
            guard let headerHeight, let contentHeight, let fullHeight else { return .large }
            let sheet = ShortSheet(header: headerHeight, content: contentHeight, keyboardBar: barHeight)
            return switch sheet.rest(full: fullHeight) {
            case .full: .large
            case .content(let height): .height(height)
            }
        }
    }

    /// Where it rests and the large height. While a field types, only the place it is in: iOS throws a sheet that can
    /// grow to its largest height as the keys come up, which took Add link's field from under its header (issue 357;
    /// the simulator, 2026-12-07).
    private var detents: Set<PresentationDetent> {
        barHeight > 0 ? [detent.wrappedValue] : [rest, .large]
    }

    /// The sheet's place: where it rests, or the large height once pulled up. Read from the rest, so a rest that
    /// changes (the content measured, the keyboard's bar) moves a sheet at rest with it.
    private var detent: Binding<PresentationDetent> {
        Binding {
            isPulledUp ? .large : rest
        } set: {
            // Before the content is measured the rest is the large height too: a write of it then is no pull-up, or
            // a short sheet would stay at full height once measured.
            isPulledUp = $0 == .large && rest != .large
        }
    }
}

extension SheetFrame where Trailing == Never {
    /// A sheet with its close button and, where it keeps a change, the ✓.
    init(
        title: String?,
        line: String?,
        height: Height = .large,
        done: (() -> Void)? = nil,
        canBeDone: Bool = true,
        @ViewBuilder content: () -> Content
    ) {
        self.title = title
        self.line = line
        self.height = height
        self.done = done
        self.canBeDone = canBeDone
        trailing = nil
        self.content = content()
    }
}
