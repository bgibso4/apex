import SwiftUI

/// "Deload", beside what is a deload: a week of a lift's sheet and a week's row in Weeks (Ben, 2026-12-01: "like
/// we have in the exercise detail within progression tab"). The colour is its row's, and it sits on the baseline
/// of what it is beside, as the demo's inline span does.
struct DeloadTag: View {
    /// The gap between the tag and what it stands beside: the preview demo's `margin-left:6px`
    /// (design/export/app/preview.dc.html, a lift's week).
    static let gap: CGFloat = 6

    var body: some View {
        Text("Deload")
            .font(Tokens.Typography.metricLabel)
    }
}
