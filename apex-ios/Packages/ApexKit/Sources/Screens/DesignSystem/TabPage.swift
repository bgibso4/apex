import Core
import SwiftUI

/// A tab's page: it opens on its large title and the line under it, which scroll away with the content; once the
/// title has gone under the bar the small one shows at the bar's centre, over the bar's soft edge, and once the
/// line has gone it shows under the small title. Every tab has this layout, and only Home's title is the wordmark
/// (APEX README, "Large titles": owner 2026-11-24, amended by Home turn 37c). The line in the bar is Ben's (2026-
/// 11-30: "we might want to put the subheader there as well": design/README.md, "Decided by Ben"). The fades are
/// `Core.TabTitleReveal`.
///
/// The page's content brings its own gap under the header. Scrolled to its end, the content stops a section's gap
/// above the tab bar, as a pushed page's does (Ben, 2026-11-30: design/README.md, "Decided by Ben").
struct TabPage<Large: View, Small: View, Content: View>: View {
    /// The line under the large title: where the run is, "Pillars · Week 3 of 11 · Hypertrophy". Nil for a tab
    /// that has nothing to say there.
    var subheader: String?
    /// Whether the title and its line are in place. Home's rise in as it arrives, with its cards (`rises`).
    var hasArrived = true
    /// Each change puts the page back at its top at once, unanimated: the Workout tab's, at every pick on its strip,
    /// as the demo's `scrollTop = 0` does (design/export/app/workout.dc.html).
    var returnsToTop = 0
    /// Where the large title's row sits: a tab's place, or the bar's top on a page whose bar holds nothing.
    var titlePlace = TabTitlePlace.underBar
    @ViewBuilder let large: Large
    @ViewBuilder let small: Small
    @ViewBuilder let content: Content

    /// The height of the large title's row and the line under it, once they have been laid out.
    @State private var headerHeight = 0.0
    @State private var reveal = TabTitleReveal(scrolled: 0, titleHeight: 0, headerHeight: 0)
    /// Where the page was at its last report: the bar is shown again from it when the header's height changes (a
    /// line put in or taken out under the title) without the page moving.
    @State private var lastGeometry: ScrollGeometry?
    /// Whether the bar shows its soft edge (`BarEdge`): the page starts into the bar, so left to the system the
    /// edge would be drawn over the title at rest.
    @State private var showsEdge = false
    /// The page's width, once laid out: the line in the bar is held to the room the bar's buttons leave.
    @State private var pageWidth = 0.0
    /// The small title's own width, as laid out alone: it is framed to whole pixels from it (`PixelGrid`).
    @State private var smallWidth = 0.0
    @Environment(\.displayScale) private var scale
    /// How far down the screen the bar ends: the page's top safe area, where the bar's band stops being whole.
    @State private var barFoot = 0.0

    // Instance constants: a generic type cannot hold a static one.

    /// The large title's row: the Home demo's (`rowH` in design/export/app/home.dc.html), and the Workout tab's by
    /// workout-decisions 22a ("at Home's heights").
    private let titleRow: CGFloat = 52
    /// The demos' gap between the large title's row and the line under it.
    private let titleToLine: CGFloat = 2
    /// How far into the bar the page starts: the demos draw a tab's title row 50 pt under the status bar (Workout:
    /// `top:54px`, `padding:4px`, a 46 pt spacer; Home's wordmark row in the same place), where iOS ends its inline
    /// bar 62 pt under it on an iPhone 17 (the status bar 8 pt taller than the demo's 54, and the bar's own room
    /// under its buttons). Measured in the pictures as 11.7 and 12.0 pt on Home and the Workout tab
    /// (docs/specs/2026-11-30-crispness-investigation.md, section 7). The bar's height is the system's, so the page
    /// starts that much higher instead (Ben, 2026-12-01: the aligned title "is right"). It is measured on the
    /// iPhone 17 the pictures are of; a phone with another status bar puts the title a few points off the demo.
    private let intoBar: CGFloat = 12
    /// The gap between the small title and the line under it in the bar: Ben's review of Home, 2026-11-30.
    private let smallToLine: CGFloat = 1
    /// The room the bar keeps on each side of its title: the gear's 44 pt glass 16 pt in from the screen's edge (APEX
    /// README, "Large titles"), and the gap iOS kept between a button and its title (issue 134). The bar's title is
    /// held to the room between, on the screen's centre, and its line is cut there (Ben, 2026-12-04: "left adjusted
    /// again": a long line once moved the title off the centre).
    private let barSide: CGFloat = 76
    /// The bar's row of buttons, at its top, and the bar's own room under it: iOS 27's inline bar is 54 pt on an
    /// iPhone 17. The small title is centred on the row (APEX README: "centered on the gear's row"), where iOS
    /// centred its own title item, 32 pt above the bar's foot (measured in the pictures, issue 361). Assumed, as
    /// `intoBar` is: the bar's height is the system's, and another phone may draw it a few points otherwise.
    private let buttonRow: CGFloat = 44
    private let underButtonRow: CGFloat = 10
    /// A title at the bar's top starts this far under the status bar: Workout complete's live demo, its page's
    /// `padding:4px` (design/export/app/live.dc.html, `stepSum`).
    private let barTopPadding: CGFloat = 4
    /// And its title row: the demo's `min-height:44px`, the height of the small title's row it lies under.
    private let barTopRow: CGFloat = 44
    /// The bar's band, the Home demo's header edge (design/export/app/home.dc.html, the `hdrStd` layer): a box from
    /// the screen's top to 28 pt under the bar (`bottom:-28px`), the page's colour at 96% at its top and 92% at 72%
    /// of its height, nothing at its foot, under a mask whole to 76% and clear at its foot. The demo's
    /// `blur(16px)` is the system's soft edge under it.
    private let bandBelow: CGFloat = 28
    private let bandTop = 0.96
    private let bandMiddle = 0.92
    private let bandMiddleAt = 0.72
    private let bandMaskEndsAt = 0.76

    /// Shows the bar's title and line for where the page is. Set only when what shows changes: at rest and far
    /// down the page every report gives the same answer.
    private func show(_ geometry: ScrollGeometry) {
        lastGeometry = geometry
        let scrolled = geometry.contentOffset.y + geometry.contentInsets.top
        let shown = TabTitleReveal(
            scrolled: scrolled,
            titleHeight: titleRowHeight,
            headerHeight: headerHeight,
            intoBar: revealIntoBar,
            titleInBar: titlePlace == .barTop
        )
        if shown != reveal {
            reveal = shown
        }
        // A title in the bar is under the soft edge too: the edge waits for the small title, as the band does, or it
        // would blur the large one while it is still the one to read.
        let edge =
            switch titlePlace {
            case .underBar: BarEdge.shows(scrolled: scrolled, rest: 0)
            case .barTop: shown.small > 0
            }
        if edge != showsEdge {
            showsEdge = edge
        }
    }

    var body: some View {
        ScrollViewReader { proxy in
            page.onChange(of: returnsToTop) { proxy.scrollTo(Self.top, anchor: .top) }
        }
    }

    /// What `returnsToTop` scrolls to: the page's first row.
    private static var top: String { "top" }

    private var page: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                VStack(alignment: .leading, spacing: titleToLine) {
                    // Each goes as its copy in the bar comes, so it is never read twice and never shows blurred
                    // at the bar's left beside the one at its centre (Ben, 2026-12-01: "weirdly not centered").
                    large
                        .frame(height: titleRowHeight)
                        .opacity(reveal.large)
                    if let subheader {
                        // Closer to the title than a card is.
                        Text(subheader)
                            .font(Tokens.Typography.value)
                            .foregroundStyle(Tokens.Color.textSecondary)
                            .lineLimit(1)
                            .opacity(reveal.pageLine)
                    }
                }
                .onGeometryChange(for: Double.self) { proxy in
                    proxy.size.height
                } action: { height in
                    headerHeight = height
                    if let lastGeometry { show(lastGeometry) }
                }
                .rises(order: 0, when: hasArrived)
                .id(Self.top)
                content
            }
            .padding(.horizontal, Tokens.Spacing.screenPadding)
            .padding(.bottom, Tokens.Spacing.sectionGap)
        }
        .contentMargins(.top, -pageIntoBar, for: .scrollContent)
        .onGeometryChange(for: Double.self) { proxy in
            proxy.size.width
        } action: { width in
            pageWidth = width
        }
        .onGeometryChange(for: Double.self) { proxy in
            proxy.safeAreaInsets.top
        } action: { top in
            barFoot = top
        }
        // Over the content, under the bar's title: the title and its line are read over the band, never over the
        // content's own text (Ben, 2026-12-04: "quite hard to see that line"). The system's soft edge alone left
        // the content under the line almost sharp.
        .overlay(alignment: .top) { band }
        // The page draws the bar's title itself, over the band, and puts nothing at the bar's centre: iOS sometimes
        // never put a centre item of a fixed width into the bar, and the title was missing until the page was built
        // again (issue 361: Progress's, 9 of 720 pictures). Under the bar's buttons, which take their own touches.
        .overlay(alignment: .top) { barTitle }
        .onScrollGeometryChange(for: ScrollGeometry.self) { geometry in
            geometry
        } action: { _, geometry in
            show(geometry)
        }
        // A scroll view does not deliver every report when several come in one frame (`PushedPage.follow`): where
        // the page comes to rest is read again, so nothing is left showing in the bar over a page back at its top.
        .onScrollPhaseChange { _, phase, context in
            if phase == .idle { show(context.geometry) }
        }
        // Left to itself the bar draws a hard line once content is under it; soft blurs what is under, and is
        // hidden until content has scrolled under the bar.
        .scrollEdgeEffectStyle(.soft, for: .top)
        .scrollEdgeEffectHidden(!showsEdge, for: .top)
        // The page draws its own large title. Left on automatic, the bar kept a row for the system's large one under
        // the buttons while it held the small title at its centre, and the page started 52 pt lower; inline, it never
        // can, whatever the bar holds.
        .navigationBarTitleDisplayMode(.inline)
        // With nothing at its centre and no button, a tab's bar was taken away (Progress, Run), and the page moved up
        // by its height: the bar stays, whatever it holds, for the title drawn over it.
        .toolbarVisibility(.visible, for: .navigationBar)
    }

    /// The large title's row: a tab's 52, or the live demo's 44 at the bar's top (Workout complete's
    /// `min-height:44px`, the small title's row it lies under).
    private var titleRowHeight: CGFloat {
        switch titlePlace {
        case .underBar: titleRow
        case .barTop: barTopRow
        }
    }

    /// How far into the bar the page starts at rest. At the bar's top the page starts the demo's 4 pt (`padding:4px`)
    /// under the status bar, almost the whole bar's height up.
    private var pageIntoBar: CGFloat {
        switch titlePlace {
        case .underBar: intoBar
        case .barTop: buttonRow + underButtonRow - barTopPadding
        }
    }

    /// Where the fades are counted from, as `TabTitleReveal.intoBar` takes it: how far above that line the page's top
    /// is at rest. From the bar's foot for a tab's title, which goes under the bar; from the bar's top for a title
    /// that starts in the bar, 4 pt under it, so the title is whole at rest and gives way to the small one as it
    /// scrolls up past the status bar's foot (the demo swaps them 30 pt in).
    private var revealIntoBar: CGFloat {
        switch titlePlace {
        case .underBar: intoBar
        case .barTop: -barTopPadding
        }
    }

    /// The bar's title: the small title and, when the page has one, the line under it, held to the room the bar's
    /// buttons leave and centred on their row. The line is cut at the room's end, so a long one never moves the title
    /// off the screen's centre (issue 134).
    private var barTitle: some View {
        // The small title stays centred on the buttons' row: an unseen copy of the line above it balances the one
        // under it.
        VStack(spacing: smallToLine) {
            if let subheader { barLine(subheader).hidden() }
            smallOnTheGrid.opacity(reveal.small)
            if let subheader { barLine(subheader).opacity(reveal.line) }
        }
        .frame(width: barRoom, height: buttonRow)
        .frame(maxWidth: .infinity)
        .padding(.top, max(barFoot - underButtonRow - buttonRow, 0))
        .frame(maxHeight: .infinity, alignment: .top)
        .ignoresSafeArea(edges: .top)
        .allowsHitTesting(false)
    }

    /// The line in the bar: the scale's small label, as the Program card's "Week 3 of 11". Cut at its end.
    private func barLine(_ text: String) -> some View {
        Text(text)
            .font(Tokens.Typography.metricLabel)
            .foregroundStyle(Tokens.Color.textSecondary)
            .lineLimit(1)
    }

    /// The width of the bar's title: the page's, less the room the buttons keep on each side. Nil until the page has
    /// been laid out. Its pixels are odd or even as the screen's are (`barSide` is a whole number of points on both
    /// sides), so centred on the screen it starts on a whole pixel.
    private var barRoom: CGFloat? {
        pageWidth > 0 ? max(pageWidth - 2 * barSide, 0) : nil
    }

    /// The width the small title is framed to: whole pixels, odd or even as the room is, and so as the screen is.
    /// Nil until both are laid out.
    private var smallFrame: CGFloat? {
        guard let barRoom, smallWidth > 0 else { return nil }
        return PixelGrid.width(smallWidth, centredIn: barRoom, scale: scale)
    }

    /// The small title framed to whole pixels, odd or even as the screen is, and drawn from the frame's leading edge,
    /// so it starts on a whole pixel. Centred at a fractional x, the wordmark's raster mark was snapped half a pixel
    /// one way or the other from one run to the next, while the letters beside it did not move (issue 134).
    private var smallOnTheGrid: some View {
        small
            .fixedSize()
            .onGeometryChange(for: Double.self) { proxy in
                proxy.size.width
            } action: { width in
                smallWidth = width
            }
            .frame(width: smallFrame, alignment: .leading)
    }

    /// The bar's dark band: from the screen's top to the bar's foot, then fading out under it. It comes in as the
    /// page scrolls (`TabTitleReveal.band`), so a page at rest has none.
    private var band: some View {
        LinearGradient(
            stops: [
                .init(color: Tokens.Color.fieldBase.opacity(bandTop), location: 0),
                .init(color: Tokens.Color.fieldBase.opacity(bandMiddle), location: bandMiddleAt),
                .init(color: Tokens.Color.fieldBase.opacity(0), location: 1),
            ],
            startPoint: .top,
            endPoint: .bottom
        )
        .mask {
            LinearGradient(
                stops: [.init(color: .black, location: bandMaskEndsAt), .init(color: .clear, location: 1)],
                startPoint: .top,
                endPoint: .bottom
            )
        }
        .frame(height: barFoot + bandBelow)
        .frame(maxHeight: .infinity, alignment: .top)
        .ignoresSafeArea(edges: .top)
        .opacity(reveal.band)
        .allowsHitTesting(false)
    }
}
