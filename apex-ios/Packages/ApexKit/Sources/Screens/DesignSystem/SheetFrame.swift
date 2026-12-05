import Core
import SwiftUI

/// The app's sheet: the system's, with its grabber and the dimmed screen behind, holding its first page
/// (`SheetPage`: a glass close button at the top left, the title centred and one line under it). Swiping down or
/// tapping outside closes it, as the system does. Its fill is the demos' own, solid, and never the system's glass:
/// the page does not read through it (Ben, 2026-11-30: design/README.md, "Decided by Ben"), and its edge is the demos'
/// rim, 1 pt of white at 12% (`border:1px solid rgba(255,255,255,0.12)`), following the sheet's corners.
/// Design: APEX README, Actions › Sheets.
struct SheetFrame<Content: View, Trailing: View>: View {
    enum Height {
        /// The large sheet, which stops under the status bar.
        case large
        /// As tall as what it holds.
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
        .presentationDetents(detents)
        .presentationBackground {
            Tokens.Color.sheet
                .overlay { ContainerRelativeShape().strokeBorder(Tokens.Color.sheetRim, lineWidth: rimWidth) }
        }
        .presentationDragIndicator(.visible)
    }

    private var detents: Set<PresentationDetent> {
        switch height {
        case .large: [.large]
        // Until the content has been measured, the system's own half sheet.
        case .content:
            // Rounded up: a fraction of a point short would let a sheet at rest scroll by it. While a field types,
            // the keyboard's bar is inset at the foot of the sheet's scroll view, so the sheet grows by it: without
            // that, Add link's field was scrolled up under the header to keep its 24 pt above the bar (issue 357,
            // Ben's phone). `ShortSheet` holds the sum.
            [
                headerHeight.flatMap { header in
                    contentHeight.map {
                        .height(ShortSheet(header: header, content: $0, keyboardBar: barHeight).height)
                    }
                } ?? .medium
            ]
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
