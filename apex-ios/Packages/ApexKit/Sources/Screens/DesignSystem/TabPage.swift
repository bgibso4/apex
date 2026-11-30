import Core
import SwiftUI

/// A tab's page: it opens on its large title, which scrolls away with the content; once that has gone under the
/// bar the small title shows at the bar's centre, over the bar's soft edge. Every tab has this layout, and only
/// Home's title is the wordmark (APEX README, "Large titles": owner 2026-11-24, amended by Home turn 37c). The
/// fade is `Core.TabTitleReveal`.
///
/// The page's content brings its own gap under the large title: Home's line under the wordmark sits closer to it
/// than a card does.
struct TabPage<Large: View, Small: View, Content: View>: View {
    @ViewBuilder let large: Large
    @ViewBuilder let small: Small
    @ViewBuilder let content: Content

    /// The height of the large title's row, once it has been laid out.
    @State private var titleHeight = 0.0
    @State private var reveal = TabTitleReveal(scrolled: 0, titleHeight: 0)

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
        }
        .onScrollGeometryChange(for: Double.self) { geometry in
            geometry.contentOffset.y + geometry.contentInsets.top
        } action: { _, scrolled in
            // Set only when what shows changes: at rest and far down the page every report gives the same answer.
            let shown = TabTitleReveal(scrolled: scrolled, titleHeight: titleHeight)
            if shown != reveal {
                reveal = shown
            }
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
