import SwiftUI

/// "Start program", pinned above the tab bar, the page fading out under it. The fade starts a section's gap above
/// the button, where the page's last card stops when it is scrolled to its end (`PushedPage`), so that card is
/// clear of it (Ben, 2026-11-30: design/README.md, "Decided by Ben"; the demo starts it 36 px above).
/// Design: overview-decisions turn 11 (14a): "Start program (blue, as Start Workout) is pinned above the tab bar, the
/// page fading under it". The other measurements are the preview demo's (design/export/app/preview.dc.html).
struct StartBar: View {
    let start: () -> Void

    private enum Metric {
        static let aboveTabBar: CGFloat = 16
        /// The fade is clear at its top, nearly the field two fifths down, and the field at its foot.
        static let nearlyField = 0.92
        static let nearlyFieldStop = 0.4
    }

    var body: some View {
        Button("Start program", action: start)
            .buttonStyle(.primary)
            .padding(.horizontal, Tokens.Spacing.screenPadding)
            .padding(.bottom, Metric.aboveTabBar)
            .background(alignment: .bottom) {
                LinearGradient(
                    stops: [
                        .init(color: Tokens.Color.fieldBase.opacity(0), location: 0),
                        .init(
                            color: Tokens.Color.fieldBase.opacity(Metric.nearlyField), location: Metric.nearlyFieldStop),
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
