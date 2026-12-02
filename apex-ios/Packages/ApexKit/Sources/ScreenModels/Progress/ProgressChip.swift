/// The Progress tab's range control (progress-decisions, Locked "Range control": Program · 6M · 1Y · All, 6a; 6M is
/// the one first shown, turn 7).
public nonisolated enum ProgressChip: String, CaseIterable, Sendable {
    case program, sixMonths, year, all

    public var title: String {
        switch self {
        case .program: "Program"
        case .sixMonths: "6M"
        case .year: "1Y"
        case .all: "All"
        }
    }

    /// The days from a page's first to its last: 26 weeks for 6M and 52 for 1Y, as the demo's dates have them
    /// (Nov 11 back to May 13). Nil where a page is not a count of days.
    var span: Int? {
        switch self {
        case .sixMonths: 182
        case .year: 364
        case .program, .all: nil
        }
    }
}
