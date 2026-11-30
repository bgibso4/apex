import Core
import SwiftUI

/// A tab's page: it opens on its large title, which scrolls away with the content; once that has gone under the
/// bar the small title shows at the bar's centre, over the bar's soft edge. Every tab has this layout, and only
/// Home's title is the wordmark (APEX README, "Large titles": owner 2026-11-24, amended by Home turn 37c). The
/// fade is `Core.TabTitleReveal`.
///
/// The page's content brings its own gap under the large title: Home's line under the wordmark sits closer to it
/// than a card does. Scrolled to its end, the content stops a section's gap above the tab bar, as a pushed page's
/// does (Ben, 2026-11-30: design/README.md, "Decided by Ben").
struct TabPage<Large: View, Small: View, Content: View>: View {
    @ViewBuilder let large: Large
    @ViewBuilder let small: Small
    @ViewBuilder let content: Content

    /// The height of the large title's row, once it has been laid out.
    @State private var titleHeight = 0.0
    @State private var reveal = TabTitleReveal(scrolled: 0, titleHeight: 0)

    /// Shows the small title for where the page is. Set only when what shows changes: at rest and far down the
    /// page every report gives the same answer.
    private func show(_ geometry: ScrollGeometry) {
        let shown = TabTitleReveal(
            scrolled: geometry.contentOffset.y + geometry.contentInsets.top, titleHeight: titleHeight)
        if shown != reveal {
            reveal = shown
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                large
                    .onGeometryChange(for: Double.self) { proxy in
                        proxy.size.height
                    } action: { height in
                        titleHeight = height
                    }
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
        // the page comes to rest is read again, so a small title is never left showing over a page back at its top.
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
                small.opacity(reveal.small)
            }
        }
    }
}
