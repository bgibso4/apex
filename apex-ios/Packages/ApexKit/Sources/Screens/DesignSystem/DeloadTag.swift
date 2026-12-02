import SwiftUI

/// "· Deload", beside what is a deload: a week of a lift's sheet and a week's row in Weeks (Ben, 2026-12-01: "like
/// we have in the exercise detail within progression tab"). The app's " · " stands between it and what it is beside
/// (Ben, 2026-12-01: "put that little dot separator there instead"; the demo draws a bare 6 px gap). The colour is
/// its row's, and it sits on the baseline of what it is beside, as the demo's inline span does. What holds it sets
/// no spacing of its own: the separator's spaces are the gap.
struct DeloadTag: View {
    var body: some View {
        Text(" · Deload")
            .font(Tokens.Typography.metricLabel)
    }
}
