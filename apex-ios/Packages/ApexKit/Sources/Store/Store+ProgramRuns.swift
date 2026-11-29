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
            try database.execute(
                sql: "UPDATE program_run SET ended_on = ?, updated_at = MAX(?, created_at) WHERE ended_on IS NULL",
                arguments: [day.iso, made]
            )
            try database.execute(
                sql: """
                    INSERT INTO program_run (id, program_id, started_on, created_at, updated_at)
                    VALUES (?, ?, ?, ?, ?)
                    """,
                arguments: [Stored.id(UUID()), programID, day.iso, made, made]
            )
        }
    }
}
