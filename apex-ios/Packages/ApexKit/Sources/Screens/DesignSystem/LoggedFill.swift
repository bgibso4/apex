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
            // Sized, not scaled, so its edge falls on the same pixels as a frame of that size.
            GeometryReader { space in
                Rectangle()
                    .fill(Tokens.Color.moss)
                    .frame(
                        width: space.size.width * (edge == .leading ? share : 1),
                        height: space.size.height * (edge == .bottom ? share : 1)
                    )
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
            }
        }
    }
}
