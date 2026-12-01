import ScreenModels
import SwiftUI

/// A clock on the card: counting down to a moment, or up from one. Live, it is the system's timer text, which the
/// phone runs between two moments by itself (decision 1: "the phone can count a clock down by itself"); it counts
/// up once the moment has passed. Frozen, it is the words at that moment, as the live workout's own clock says them.
struct CardClockText: View {
    enum Way {
        /// "1:42": what is left, rounded up so it never reads 0:00 while it runs.
        case countdown(until: Date)
        /// "42:10": how long since.
        case countUp(since: Date)
    }

    let way: Way
    let clock: ClockDrawing

    var body: some View {
        switch (clock, way) {
        case (.live, .countdown(let date)), (.live, .countUp(let date)):
            Text(date, style: .timer)
        case (.frozen(let moment), .countdown(let date)):
            Text(verbatim: LiveWorkoutModel.clock(date.timeIntervalSince(moment).rounded(.up)))
        case (.frozen(let moment), .countUp(let date)):
            Text(verbatim: LiveWorkoutModel.clock(moment.timeIntervalSince(date)))
        }
    }
}
