import Core

/// What a slot of a page's charts holds (progress-decisions, Locked "Training charts": weekly on Program and 6M,
/// monthly on 1Y and All; All a bar a quarter from two years to six and a half-year past that).
nonisolated enum ProgressBucket: Equatable, Sendable {
    case week, month, quarter, halfYear

    static func of(_ chip: ProgressChip, over days: ClosedRange<Day>) -> Self {
        switch chip {
        case .program, .sixMonths: return .week
        case .year: return .month
        case .all:
            let months = Month(containing: days.upperBound).months(since: Month(containing: days.lowerBound)) + 1
            return months <= 24 ? .month : months <= 72 ? .quarter : .halfYear
        }
    }

    /// How many months a slot holds. Nil for a week.
    var months: Int? {
        switch self {
        case .week: nil
        case .month: 1
        case .quarter: 3
        case .halfYear: 6
        }
    }

    /// "by month": after the count of weeks in Training's header (the demo's "53 weeks · by month").
    var note: String? {
        switch self {
        case .week: nil
        case .month: "by month"
        case .quarter: "by quarter"
        case .halfYear: "by half-year"
        }
    }

    /// Which slot `day` is in, counted from the slot `first` is in. Nil for a week: a week is its own slot.
    func slot(of day: Day, from first: Day) -> Int? {
        months.map { Month(containing: day).months(since: Month(containing: first)) / $0 }
    }
}
