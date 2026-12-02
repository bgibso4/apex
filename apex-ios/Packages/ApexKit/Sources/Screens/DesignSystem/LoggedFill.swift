import ScreenModels
import SwiftUI

/// A week of a finished run filled in moss by its share done, from `edge`: the left of a bar (`BlockBars`, Home's
/// celebration card) or the foot of a column (`BlockColumns`, the ended program's card). Nothing for any other
/// week. Design: the Home demo's ended card; Home Explorations 15a and 17a.
struct LoggedFill: View {
    let fill: WeekBar.Fill
    /// `.leading` or `.bottom`.
    let edge: UnitPoint

    var body: some View {
        if case .logged(let share) = fill {
            Rectangle()
                .fill(Tokens.Color.moss)
                .scaleEffect(x: edge == .leading ? share : 1, y: edge == .bottom ? share : 1, anchor: edge)
        }
    }
}
