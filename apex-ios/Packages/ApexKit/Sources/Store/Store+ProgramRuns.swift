import Core
import Foundation
import GRDB
import Training

/// The `program_run` table: every statement that reads or writes it.
extension Store: ProgramsStorage {
    /// The run the app is on: the one that has not ended, of which the table holds one at most. Nil when no
    /// program is active.
    public func currentRun() throws -> ProgramRun? {
        let row = try queue.read { database in
            try Row.fetchOne(database, sql: "SELECT program_id, started_on FROM program_run WHERE ended_on IS NULL")
        }
        guard let row else { return nil }
        let startedOn: String = row["started_on"]
        guard let day = Day(iso: startedOn) else { throw StoreError.notADay(startedOn) }
        return ProgramRun(programID: row["program_id"], startedOn: day)
    }

    /// Starts a run of the program on `day`, and ends the run the app was on, that day. One transaction: both
    /// happen, or neither.
    public func startRun(of programID: Program.ID, on day: Day) throws {
        let made = Stored.instant(now())
        try queue.write { database in
            try Self.endCurrentRun(on: day, at: made, in: database)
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
        let changed = Stored.instant(now())
        try queue.write { database in
            try Self.endCurrentRun(on: day, at: changed, in: database)
        }
    }

    /// The run that ended last: by the day it ended, then by when it was made, then by id, so the answer is the
    /// same every time. Nil when none has ended.
    public func lastEndedRun() throws -> EndedRun? {
        let row = try queue.read { database in
            try Row.fetchOne(
                database,
                sql: """
                    SELECT program_id, ended_on FROM program_run WHERE ended_on IS NOT NULL
                    ORDER BY ended_on DESC, created_at DESC, id DESC LIMIT 1
                    """
            )
        }
        guard let row else { return nil }
        let endedOn: String = row["ended_on"]
        guard let day = Day(iso: endedOn) else { throw StoreError.notADay(endedOn) }
        return EndedRun(programID: row["program_id"], endedOn: day)
    }

    /// The one statement that ends a run, for a tap on End program and for the next program starting alike.
    /// `day` is the run's last day, and never before its first: a phone whose date went back since the run began
    /// (the date line, a clock set back) ends it on its first day. Days are written `2026-08-03`, so the greater
    /// text is the later day.
    private static func endCurrentRun(on day: Day, at instant: String, in database: Database) throws {
        try database.execute(
            sql: """
                UPDATE program_run SET ended_on = MAX(?, started_on), updated_at = MAX(?, created_at)
                WHERE ended_on IS NULL
                """,
            arguments: [day.iso, instant]
        )
    }
}
