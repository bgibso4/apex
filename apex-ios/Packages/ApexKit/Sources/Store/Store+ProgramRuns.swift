import Core
import Foundation
import GRDB
import ScreenModels
import Training

/// The `program_run` table: every statement that reads or writes it.
extension Store: ProgramsStorage {
    /// The run the app is on: the one made last, by the clock of the phone that made it. Nil when no program has
    /// been started. Runs made in the same millisecond have no last one; the greater id is then the answer, so it
    /// is the same every time.
    public func currentRun() throws -> ProgramRun? {
        let row = try queue.read { database in
            try Row.fetchOne(
                database,
                sql: "SELECT program_id, started_on FROM program_run ORDER BY created_at DESC, id DESC LIMIT 1"
            )
        }
        guard let row else { return nil }
        let startedOn: String = row["started_on"]
        guard let day = Day(iso: startedOn) else { throw StoreError.notADay(startedOn) }
        return ProgramRun(programID: row["program_id"], startedOn: day)
    }

}

extension Store {
    public func startRun(of programID: Program.ID, on day: Day) throws {
        let made = Stored.instant(now())
        try queue.write { database in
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
