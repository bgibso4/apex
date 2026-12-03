import Core
import Foundation
import Training

/// A month on Runs (run-decisions 9a): its runs' rows, newest first, under its name with what it adds up to.
public nonisolated struct RunMonth: Equatable, Sendable, Identifiable {
    /// "August"; "December 2025" when not this year's.
    public let name: String
    /// "3 runs · 12.2 mi".
    public let note: String
    public let rows: [RunRow]

    public var id: String { name }

    /// `runs`, newest first, by the calendar month of their day, the newest month first.
    static func months(of runs: [LoggedRun], today: Day, measures: Measures) -> [Self] {
        var months: [(month: Month, runs: [LoggedRun])] = []
        for run in runs {
            let month = Month(containing: run.day)
            if months.last?.month == month {
                months[months.count - 1].runs.append(run)
            } else {
                months.append((month, [run]))
            }
        }
        return months.map { month, runs in
            let name = month.first.formatted(Date.FormatStyle(locale: .english).month(.wide))
            let year = month.first.year == today.year ? "" : " \(month.first.year)"
            let count = runs.count == 1 ? "1 run" : "\(runs.count) runs"
            let meters = runs.reduce(0) { $0 + $1.meters }
            return Self(
                name: name + year,
                note: "\(count) · \(measures.distanceWithUnit(meters))",
                rows: runs.map { RunRow($0, measures: measures) })
        }
    }
}
