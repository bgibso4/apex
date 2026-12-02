import Core
import Foundation

/// A page of a chip: the days it holds and what the header says between the arrows (progress-decisions, Locked
/// "Paging" and "Period label"; plan 2026-12-02-progress, rules 1 to 4).
package nonisolated struct ProgressPeriod: Equatable, Sendable {
    package let days: ClosedRange<Day>
    /// The dates, or on Program the program's name.
    package let label: String
    /// Program's: its dates, at the right of Main lifts (16a).
    package let dates: String?
    /// Program's: the run the page is of.
    let run: ProgressRun?

    /// A chip's pages, the latest first; never none. `first` is the first day the app knows of (a run's first day
    /// or the first finished workout's, whichever is earlier), and `runs` every run it knows, the newest first.
    package static func periods(
        of chip: ProgressChip, today: Day, since first: Day?, runs: [ProgressRun]
    ) -> [Self] {
        let first = min(first ?? today, today)
        switch chip {
        case .program:
            guard !runs.isEmpty else { return [Self(days: today...today, label: "No program", dates: nil, run: nil)] }
            return runs.map {
                Self(days: $0.days, label: $0.progress.program.name, dates: written($0.days, today: today), run: $0)
            }
        case .all:
            return [Self(first...today, today: today)]
        case .sixMonths, .year:
            guard let span = chip.span else { return [] }
            // A page back ends the day before the one after it begins.
            let ends = sequence(first: today) { $0.adding(days: -(span + 1)) }
            let pages = ends.prefix { $0 >= first }.map { end in
                Self(max(end.adding(days: -span), first)...end, today: today)
            }
            return pages.isEmpty ? [Self(today...today, today: today)] : pages
        }
    }

    private init(days: ClosedRange<Day>, label: String, dates: String?, run: ProgressRun?) {
        self.days = days
        self.label = label
        self.dates = dates
        self.run = run
    }

    private init(_ days: ClosedRange<Day>, today: Day) {
        self.init(days: days, label: Self.written(days, today: today), dates: nil, run: nil)
    }

    /// "May 13 – Nov 11" with both ends in today's year, else "Nov ’25 – May ’26" (the demo's labels).
    static func written(_ days: ClosedRange<Day>, today: Day) -> String {
        let year = Date.FormatStyle(locale: .english).year(.twoDigits)
        let ends = [days.lowerBound, days.upperBound]
        if ends.allSatisfy({ $0.formatted(year) == today.formatted(year) }) {
            return ends.map(\.monthAndDay).joined(separator: " – ")
        }
        let month = Date.FormatStyle(locale: .english).month(.abbreviated)
        return ends.map { "\($0.formatted(month)) ’\($0.formatted(year))" }.joined(separator: " – ")
    }
}
