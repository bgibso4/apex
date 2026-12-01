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
    @ViewBuilder let large: Large
    @ViewBuilder let small: Small
    @ViewBuilder let content: Content

    /// The height of the large title's row and the line under it, once they have been laid out.
    @State private var headerHeight = 0.0
    @State private var reveal = TabTitleReveal(scrolled: 0, titleHeight: 0, headerHeight: 0)
    /// Where the page was at its last report: the bar is shown again from it when the header's height changes (a
    /// line put in or taken out under the title) without the page moving.
    @State private var lastGeometry: ScrollGeometry?

    // Instance constants: a generic type cannot hold a static one.

    /// The large title's row: the Home demo's (`rowH` in design/export/app/home.dc.html), and the Workout tab's by
    /// workout-decisions 22a ("at Home's heights").
    private let titleRow: CGFloat = 52
    /// The demos' gap between the large title's row and the line under it.
    private let titleToLine: CGFloat = 2
    /// The gap between the small title and the line under it in the bar: Ben's review of Home, 2026-11-30.
    private let smallToLine: CGFloat = 1

    /// Shows the bar's title and line for where the page is. Set only when what shows changes: at rest and far
    /// down the page every report gives the same answer.
    private func show(_ geometry: ScrollGeometry) {
        lastGeometry = geometry
        let shown = TabTitleReveal(
            scrolled: geometry.contentOffset.y + geometry.contentInsets.top,
            titleHeight: titleRow,
            headerHeight: headerHeight
        )
        if shown != reveal {
            reveal = shown
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                VStack(alignment: .leading, spacing: titleToLine) {
                    large
                        .frame(height: titleRow)
                    if let subheader {
                        // Closer to the title than a card is.
                        Text(subheader)
                            .font(Tokens.Typography.value)
                            .foregroundStyle(Tokens.Color.textSecondary)
                            .lineLimit(1)
                    }
                }
                .onGeometryChange(for: Double.self) { proxy in
                    proxy.size.height
                } action: { height in
                    headerHeight = height
                    if let lastGeometry { show(lastGeometry) }
                }
                .rises(order: 0, when: hasArrived)
                content
            }
            .padding(.horizontal, Tokens.Spacing.screenPadding)
            .padding(.bottom, Tokens.Spacing.sectionGap)
        }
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
        // Left to itself the bar draws a hard line once content is under it; soft shows nothing at rest.
        .scrollEdgeEffectStyle(.soft, for: .top)
        // The page draws its own large title. Left on automatic, a bar with something at its centre keeps a row
        // for the system's large one under the buttons, and the page starts 52 pt lower.
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                // The small title stays centred on the buttons' row, whether a line is under it or not (APEX
                // README: "centered on the gear's row"): an unseen copy of the line above it balances the one under
                // it.
                VStack(spacing: smallToLine) {
                    if let subheader {
                        barLine(subheader).hidden()
                    }
                    small.opacity(reveal.small)
                    if let subheader {
                        barLine(subheader).opacity(reveal.line)
                    }
                }
            }
        }
    }

    /// The line in the bar: the scale's small label, as the Program card's "Week 3 of 11".
    private func barLine(_ text: String) -> some View {
        Text(text)
            .font(Tokens.Typography.metricLabel)
            .foregroundStyle(Tokens.Color.textSecondary)
            .lineLimit(1)
    }
}
