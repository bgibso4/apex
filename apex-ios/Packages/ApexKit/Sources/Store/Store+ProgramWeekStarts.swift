import Core
import Foundation
import GRDB
import Training

/// The `program_week_start` table: every statement that reads or writes it. A row is a time Ben chose the day his
/// week opens on, for one run: the day of the week, and the day he chose it. A run has one row a day at most
/// (`program_week_start_day`).
extension Store {
    /// Chooses `weekday` as the day the weeks of the run the app is on open on, on `day`. With no run, nothing
    /// changes. Chosen again on one day, that day's row is changed in place: which of two came last never rests
    /// on a clock. A choice is never dated before its run's first day, that run's last choice or its last resume:
    /// a phone whose date went back changes the last choice, and never dates one inside a pause he has come back
    /// from. Days are written `2026-08-03`, so the greater text is the later day.
    public func chooseWeekStart(_ weekday: Weekday, on day: Day) throws {
        let made = Stored.instant(now())
        try queue.write { database in
            try database.execute(
                sql: """
                    INSERT INTO program_week_start (id, run_id, weekday, chosen_on, created_at, updated_at)
                    SELECT ?, run.id, ?, MAX(
                        ?, run.started_on, COALESCE(MAX(choice.chosen_on), run.started_on),
                        COALESCE(
                            (SELECT MAX(resumed_on) FROM program_pause WHERE run_id = run.id), run.started_on)
                    ), ?, ?
                    FROM program_run AS run LEFT JOIN program_week_start AS choice ON choice.run_id = run.id
                    WHERE run.ended_on IS NULL
                    GROUP BY run.id
                    ON CONFLICT (run_id, chosen_on) DO UPDATE
                    SET weekday = excluded.weekday, updated_at = MAX(excluded.updated_at, created_at)
                    """,
                arguments: [Stored.id(UUID()), Stored.weekday(weekday), day.iso, made, made]
            )
        }
    }

    /// The choices of the run with the id `runID`, in the order they were made: by the day, of which a run has
    /// one row each.
    static func weekStarts(ofRun runID: String, in database: Database) throws -> [ProgramWeekStart] {
        let rows = try Row.fetchAll(
            database,
            sql: "SELECT weekday, chosen_on FROM program_week_start WHERE run_id = ? ORDER BY chosen_on",
            arguments: [runID]
        )
        return try rows.map { row in
            ProgramWeekStart(weekday: try weekday(row["weekday"]), chosenOn: try day(row["chosen_on"]))
        }
    }

    /// The day of the week a column holds. The table's check holds it to the seven; one that is none of them is
    /// reported, never replaced by a guess.
    private static func weekday(_ text: String) throws -> Weekday {
        guard let weekday = Weekday.allCases.first(where: { Stored.weekday($0) == text }) else {
            throw StoreError.notAWeekday(text)
        }
        return weekday
    }
}
