import Core
import Foundation
import GRDB
import Training

/// The `program_run` table: every statement that reads or writes it.
extension Store: ProgramsStorage {
    /// The run the app is on: the one that has not ended, of which the table holds one at most, with the times it
    /// was paused (`Store+ProgramPauses.swift`), the times the day its week opens on was chosen
    /// (`Store+ProgramWeekStarts.swift`) and the sessions its finished workouts did. Nil when no program is active.
    public func currentRun() throws -> ProgramRun? {
        // One read: the run, its pauses, its choices and its finished workouts are of one moment.
        try queue.read { database in
            let row = try Row.fetchOne(
                database, sql: "SELECT id, program_id, started_on FROM program_run WHERE ended_on IS NULL")
            guard let row else { return nil }
            return try Self.run(row, in: database, workouts: try Self.finishedWorkouts(ofRun: row["id"], in: database))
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

    /// The run that ended last: the first of `endedRuns()`. Nil when none has ended.
    public func lastEndedRun() throws -> EndedRun? {
        try endedRuns(limit: 1).first
    }

    /// Every run that has ended, the one that ended last first: by the day it ended, then by when it was made, then
    /// by id, so the order is the same every time. Each with its pauses, its chosen week days and its finished
    /// workouts, in one read. One read of workouts a run: at a few runs a year, that stays small.
    public func endedRuns() throws -> [EndedRun] {
        try endedRuns(limit: nil)
    }

    /// The first `limit` ended runs in that order, every one with none: the one place the order is written.
    private func endedRuns(limit: Int?) throws -> [EndedRun] {
        try queue.read { database in
            let rows = try Row.fetchAll(
                database,
                sql: """
                    SELECT id, program_id, started_on, ended_on FROM program_run WHERE ended_on IS NOT NULL
                    ORDER BY ended_on DESC, created_at DESC, id DESC LIMIT ?
                    """,
                // SQLite reads a negative limit as none.
                arguments: [limit ?? -1]
            )
            return try rows.map { row in
                let workouts = try Self.finishedWorkouts(ofRun: row["id"], in: database)
                return EndedRun(
                    id: row["id"],
                    run: try Self.run(row, in: database, workouts: workouts),
                    endedOn: try Self.day(row["ended_on"]),
                    workouts: workouts
                )
            }
        }
    }

    /// A `program_run` row (its `id`, `program_id` and `started_on`) as the run it is, with its pauses, its
    /// chosen week days and the sessions `workouts`, its finished workouts, did: the one place a run is built from
    /// the table. The workouts are the caller's read, so a read that has them already reads them once.
    static func run(_ row: Row, in database: Database, workouts: [WorkoutRecord]) throws -> ProgramRun {
        try run(
            id: row["id"], programID: row["program_id"], startedOn: row["started_on"], in: database, workouts: workouts)
    }

    /// The run with the id `runID`, of the program `programID`, from the day `startedOn` holds: as `run(_:in:workouts:)`.
    static func run(
        id runID: String, programID: Program.ID, startedOn: String, in database: Database, workouts: [WorkoutRecord]
    ) throws -> ProgramRun {
        ProgramRun(
            programID: programID,
            startedOn: try day(startedOn),
            pauses: try pauses(ofRun: runID, in: database),
            weekStarts: try weekStarts(ofRun: runID, in: database),
            done: workouts.compactMap(DoneSession.init)
        )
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
        // The run's own: a workout without a program has none, and goes on (plan 2026-12-04-workout-without-a-program).
        let ofTheRun = "finished_at IS NULL AND run_id = (SELECT id FROM program_run WHERE ended_on IS NULL)"
        try stopTimers(at: moment, changed: instant, of: "SELECT id FROM workout WHERE \(ofTheRun)", in: database)
        try database.execute(
            sql: """
                UPDATE workout SET
                    finished_at = MAX(
                        started_at,
                        COALESCE((SELECT MAX(logged_at) FROM workout_set WHERE workout_id = workout.id), started_at)),
                    updated_at = MAX(?, created_at)
                WHERE \(ofTheRun)
                """,
            arguments: [instant]
        )
        try removeUnbegunRun(endedOn: day, in: database)
        try database.execute(
            sql: """
                UPDATE program_run SET ended_on = MAX(?, started_on), updated_at = MAX(?, created_at)
                WHERE ended_on IS NULL
                """,
            arguments: [day.iso, instant]
        )
    }

    /// A run scheduled ahead and ended before its first day, with no workout of its own, never ran (Ben,
    /// 2026-12-03, decisions page card 1): it goes, with its pauses and chosen week days, so nothing reads it as a
    /// run that ended. One with a workout trained, so it ran: it ends on its first day, as a phone whose date went
    /// back ends it. The two are the same row otherwise, so the workout is what tells them apart.
    private static func removeUnbegunRun(endedOn day: Day, in database: Database) throws {
        let unbegun = try String.fetchOne(
            database,
            sql: """
                SELECT id FROM program_run
                WHERE ended_on IS NULL AND started_on > ?
                    AND NOT EXISTS (SELECT 1 FROM workout WHERE run_id = program_run.id)
                """,
            arguments: [day.iso]
        )
        guard let unbegun else { return }
        try database.execute(sql: "DELETE FROM program_pause WHERE run_id = ?", arguments: [unbegun])
        try database.execute(sql: "DELETE FROM program_week_start WHERE run_id = ?", arguments: [unbegun])
        try database.execute(sql: "DELETE FROM program_run WHERE id = ?", arguments: [unbegun])
    }
}
