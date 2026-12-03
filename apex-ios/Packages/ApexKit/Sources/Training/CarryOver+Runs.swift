import Core
import Foundation

/// The old app's runs and resources (`docs/plans/2026-12-03-import-runs-resources.md`): its `run_logs` as the Run
/// tab's logged runs, its `exercise_resources` as Resources' links.
extension Fitting {
    /// Each old run that fits `logged_run`. The old app kept no place: a run is the Log a run sheet's default,
    /// Treadmill (NEEDS BEN).
    mutating func loggedRuns() -> [LoggedRun] {
        old.runLogs.compactMap { row in
            guard !row.isSample else {
                drop(.sample)
                return nil
            }
            guard let miles = row.miles, miles > 0 else {
                drop(.noDistance)
                return nil
            }
            // A day is 1,440 minutes: a longer run, or one of no time, the table could not hold (or Int, at worst).
            guard let day = Day(iso: row.date), row.minutes > 0, row.minutes < 1_440, miles.isFinite,
                case let seconds = Int((row.minutes * 60).rounded()), seconds > 0
            else {
                drop(.outsideTable)
                return nil
            }
            if row.sessionID != nil { drop(.fieldNoHome("run_logs.session_id")) }
            return LoggedRun(
                day: day,
                meters: miles * DistanceUnit.miles.meters,
                seconds: seconds,
                hasIntervals: row.pickups,
                painDuring: pain(row.pain),
                painAfter: pain(row.painNextDay),
                note: row.notes.flatMap(Self.words))
        }
    }

    /// Each old resource with a title and an address, as a link of the exercise its old id is.
    mutating func links() -> [ExerciseLink] {
        old.resources.compactMap { row in
            guard let title = Self.words(row.label), let address = Self.words(row.url) else {
                drop(.blankResource)
                return nil
            }
            return ExerciseLink(
                id: UUID(),
                exerciseID: exercises.id(of: row.exerciseID),
                address: address,
                title: title,
                // The import's moment for one unreadable: the old order is then lost, the link is not.
                added: row.createdAt.flatMap(Self.utc) ?? importedAt)
        }
    }

    /// A pain on the 0 to 10 scale; one outside it is dropped and counted.
    private mutating func pain(_ value: Int?) -> Int? {
        guard let value else { return nil }
        guard (0...10).contains(value) else {
            drop(.painOutside)
            return nil
        }
        return value
    }

    /// The text trimmed; none when it is only spaces.
    private static func words(_ text: String) -> String? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    /// SQLite's `datetime('now')`: `2026-08-03 14:22:01`, UTC.
    private static func utc(_ text: String) -> Date? {
        let style = Date.ISO8601FormatStyle(dateTimeSeparator: .space, timeZone: .gmt).year().month().day()
            .time(includingFractionalSeconds: false)
        // try?: a moment in another shape is none, and the link takes the import's.
        return try? Date(text, strategy: style)
    }
}
