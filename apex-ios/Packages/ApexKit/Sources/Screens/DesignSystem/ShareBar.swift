import SwiftUI

/// A thin bar filled from the left by a share: the live workout's progress (its demo's 3 px track, a grey fill) and
/// a protocol's done bar on the Program summary (summary.dc.html: `height:4px;border-radius:2px`, moss at 75%+, grey
/// below). Drawn by hand: the charts technology is Ben's (issue 221). The caller sets its height.
struct ShareBar: View {
    let share: Double
    let fill: Color

    var body: some View {
        GeometryReader { proxy in
            Capsule().fill(Tokens.Color.border)
                .overlay(alignment: .leading) {
                    Capsule().fill(fill)
                        .frame(width: proxy.size.width * min(max(share, 0), 1))
                }
        }
        .animation(Tokens.Motion.smooth, value: share)
    }
}
