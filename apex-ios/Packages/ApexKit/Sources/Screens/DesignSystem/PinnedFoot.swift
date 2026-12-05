import SwiftUI

extension View {
    /// A page's one button, pinned above the tab bar, the page scrolling and fading out under it: a preview's Start
    /// program, and the live workout's Continue and Finish workout. The page's content stops a section's gap above
    /// the button when scrolled to its end (`PushedPage`, `LiveWorkoutView`), where the fade starts, so its last card
    /// is clear of it (Ben, 2026-11-30: design/README.md, "Decided by Ben"; the demo starts it 36 px above).
    /// Design: overview-decisions turn 11 (14a): "Start program (blue, as Start Workout) is pinned above the tab bar,
    /// the page fading under it"; the live workout's, Ben on the phone (2026-12-01: "always at the same spot at the
    /// bottom of the screen pinned above the nav bar"). The measurements are the preview demo's
    /// (design/export/app/preview.dc.html).
    func pinnedFoot(@ViewBuilder _ button: () -> some View) -> some View {
        safeAreaInset(edge: .bottom, spacing: 0) {
            PinnedFoot(button: button())
        }
    }
}

/// Outside `PinnedFoot`: a generic type cannot hold static stored properties.
private enum PinnedFootMetric {
    static let aboveTabBar: CGFloat = 16
    /// The fade is clear at its top, nearly the field two fifths down, and the field at its foot.
    static let nearlyField = 0.92
    static let nearlyFieldStop = 0.4
}

private struct PinnedFoot<Content: View>: View {
    let button: Content

    var body: some View {
        button
            // The quiet button's fill is a tint (`tonal-fill`), drawn in the demo over the page's field at the end of
            // the content. Pinned, the page scrolls under it, so the field goes under it here: without it a card's
            // words read through Continue. A blue or moss button covers it. Every pinned button has a card's corners
            // (Start program, the live workout's end button), as this field has.
            .background(Tokens.Color.fieldBase, in: RoundedRectangle(cornerRadius: Tokens.Radius.card))
            .padding(.horizontal, Tokens.Spacing.screenPadding)
            .padding(.bottom, PinnedFootMetric.aboveTabBar)
            .background(alignment: .bottom) {
                LinearGradient(
                    stops: [
                        .init(color: Tokens.Color.fieldBase.opacity(0), location: 0),
                        .init(
                            color: Tokens.Color.fieldBase.opacity(PinnedFootMetric.nearlyField),
                            location: PinnedFootMetric.nearlyFieldStop),
                        .init(color: Tokens.Color.fieldBase, location: 1),
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .padding(.top, -Tokens.Spacing.sectionGap)
                .ignoresSafeArea(edges: .bottom)
                // The page under the fade still takes its touches, as in the demo.
                .allowsHitTesting(false)
            }
    }
}
