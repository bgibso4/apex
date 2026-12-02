import ScreenModels
import SwiftUI

extension WeekBar.Fill {
    /// The colour a week is drawn in, wherever a program is drawn as its weeks: the bars of `BlockBars` and the
    /// columns of `BlockColumns`. The three greys are the Library demo's (design/export/app/library.dc.html); the
    /// grey of the week a paused run stands in is the overview demo's (program.dc.html: the done grey at 55%). A
    /// week of a run that has ended is the Home demo's empty track (`#20232A`, the border's colour), which
    /// `BlockBars` and `BlockColumns` fill with its share in moss.
    var color: Color {
        switch self {
        case .done: Tokens.Color.barDone
        case .current: Tokens.Color.accent
        case .paused: Tokens.Color.barPaused
        case .upcoming: Tokens.Color.barUpcoming
        case .plain: Tokens.Color.barPlain
        case .logged: Tokens.Color.border
        }
    }
}
