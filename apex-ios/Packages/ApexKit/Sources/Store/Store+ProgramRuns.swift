import Core
import Foundation
import GRDB
import Training

/// The `program_run` table: every statement that reads or writes it.
extension Store: ProgramsStorage {
    /// The run the app is on: the one that has not ended, of which the table holds one at most, with the times it
    /// was paused (`Store+ProgramPauses.swift`) and the times the day its week opens on was chosen
    /// (`Store+ProgramWeekStarts.swift`). Nil when no program is active.
    public func currentRun() throws -> ProgramRun? {
        // One read: the run, its pauses and its choices are of one moment.
        try queue.read { database in
            let run = try Row.fetchOne(
                database, sql: "SELECT id, program_id, started_on FROM program_run WHERE ended_on IS NULL")
            guard let run else { return nil }
            return ProgramRun(
                programID: run["program_id"],
                startedOn: try Self.day(run["started_on"]),
                pauses: try Self.pauses(ofRun: run["id"], in: database),
                weekStarts: try Self.weekStarts(ofRun: run["id"], in: database)
            )
        }
    }

    /// Starts a run of the program on `day`, and ends the run the app was on, that day. One transaction: both
    /// happen, or neither.
    public func startRun(of programID: Program.ID, on day: Day) throws {
        let moment = now()
        let made = Stored.instant(moment)
        try write { database in
            try Self.endCurrentRun(on: day, at: moment, in: database)
            try database.execute(
                sql: """
                    INSERT INTO program_run (id, program_id, started_on, created_at, updated_at)
                    VALUES (?, ?, ?, ?, ?)
                    """,
                arguments: [Stored.id(UUID()), programID, day.iso, made, made]
            )
        }
    }

    /// Ends the run the app is on, on `day`. With none, nothing changes.
    public func endRun(on day: Day) throws {
        let moment = now()
        try write { database in
            try Self.endCurrentRun(on: day, at: moment, in: database)
        }
    }

    /// The run that ended last: by the day it ended, then by when it was made, then by id, so the answer is the
    /// same every time. With its pauses, its chosen week days and its finished workouts, in one read. Nil when none
    /// has ended.
    public func lastEndedRun() throws -> EndedRun? {
        try queue.read { database in
            let row = try Row.fetchOne(
                database,
                sql: """
                    SELECT id, program_id, started_on, ended_on FROM program_run WHERE ended_on IS NOT NULL
                    ORDER BY ended_on DESC, created_at DESC, id DESC LIMIT 1
                    """
            )
            guard let row else { return nil }
            return EndedRun(
                run: ProgramRun(
                    programID: row["program_id"],
                    startedOn: try Self.day(row["started_on"]),
                    pauses: try Self.pauses(ofRun: row["id"], in: database),
                    weekStarts: try Self.weekStarts(ofRun: row["id"], in: database)
                ),
                endedOn: try Self.day(row["ended_on"]),
                workouts: try Self.finishedWorkouts(where: "run.id = ?", arguments: [row["id"] as String], in: database)
            )
        }
    }

    /// The day a column holds. What a table's check cannot see (a day no calendar has) is reported, never
    /// replaced by a guess.
    static func day(_ text: String) throws -> Day {
        guard let day = Day(iso: text) else { throw StoreError.notADay(text) }
        return day
    }

    /// The one statement that ends a run, for a tap on End program and for the next program starting alike. A run
    /// that is paused ends as any other, and its pause is left as it is: he paused, then ended, and never resumed.
    /// `day` is the run's last day, and never before its first: a phone whose date went back since the run began
    /// (the date line, a clock set back) ends it on its first day. Days are written `2026-08-03`, so the greater
    /// text is the later day.
    ///
    /// A workout of the run still in progress is finished in the same statement's transaction, as it is: at its
    /// last set logged, or at its start with none (the four-hour question's "Finish as it is"). It is of a run
    /// that is over, so it can no longer be resumed, and it must not stand in the way of the next run's. A timed
    /// set still running is logged first, with the seconds done by `moment` (`stopTimers`), so the workout ends at
    /// it.
    private static func endCurrentRun(on day: Day, at moment: Date, in database: Database) throws {
        let instant = Stored.instant(moment)
        try stopTimers(at: moment, changed: instant, in: database)
        try database.execute(
            sql: """
                UPDATE workout SET
                    finished_at = MAX(
                        started_at,
                        COALESCE((SELECT MAX(logged_at) FROM workout_set WHERE workout_id = workout.id), started_at)),
                    updated_at = MAX(?, created_at)
                WHERE finished_at IS NULL AND run_id = (SELECT id FROM program_run WHERE ended_on IS NULL)
                """,
            arguments: [instant]
        )
        try database.execute(
            sql: """
                UPDATE program_run SET ended_on = MAX(?, started_on), updated_at = MAX(?, created_at)
                WHERE ended_on IS NULL
                """,
            arguments: [day.iso, instant]
        )
    }
}
