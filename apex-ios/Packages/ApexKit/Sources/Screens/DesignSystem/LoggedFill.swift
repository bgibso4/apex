import ScreenModels
import SwiftUI

/// A week filled by its share done, in its ink, from `edge`: the left of a bar (`BlockBars`, Home's celebration
/// card) or the foot of a column (`BlockColumns`, Home's Program card, active or ended). Nothing for a week drawn
/// by the calendar. Design: the Home demo's program card (24a) and its ended card; Home Explorations 15a and 17a.
struct LoggedFill: View {
    let fill: WeekBar.Fill
    /// `.leading` or `.bottom`.
    let edge: UnitPoint

    var body: some View {
        if case .logged(let share, let ink) = fill {
            // Sized, not scaled, so its edge falls on the same pixels as a frame of that size.
            GeometryReader { space in
                Rectangle()
                    .fill(ink.color)
                    .frame(
                        width: space.size.width * (edge == .leading ? share : 1),
                        height: space.size.height * (edge == .bottom ? share : 1)
                    )
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
            }
        }
    }
}
