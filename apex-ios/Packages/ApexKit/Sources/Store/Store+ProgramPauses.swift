import Core
import Foundation
import GRDB
import Training

/// The `program_pause` table: every statement that reads or writes it. A row is a time Ben paused a run: the day
/// he paused and, once he has, the day he resumed. A run has one open pause at most (`program_pause_open`).
extension Store {
    /// Pauses the run the app is on, on `day`. With no run, or with the run already paused, nothing changes.
    /// A pause never begins before its run's first day, nor before the day that run was last resumed: a phone
    /// whose date went back pauses on the later of them. Days are written `2026-08-03`, so the greater text is the
    /// later day.
    public func pauseRun(on day: Day) throws {
        let made = Stored.instant(now())
        try queue.write { database in
            try database.execute(
                sql: """
                    INSERT INTO program_pause (id, run_id, paused_on, created_at, updated_at)
                    SELECT ?, run.id, MAX(?, run.started_on, COALESCE(MAX(pause.resumed_on), run.started_on)), ?, ?
                    FROM program_run AS run LEFT JOIN program_pause AS pause ON pause.run_id = run.id
                    WHERE run.ended_on IS NULL
                    GROUP BY run.id
                    HAVING COUNT(pause.id) = COUNT(pause.resumed_on)
                    """,
                arguments: [Stored.id(UUID()), day.iso, made, made]
            )
        }
    }

    /// Resumes the run the app is on, on `day`: its open pause gets the day. With no run, or with the run not
    /// paused, nothing changes. A resume never comes before its pause: a phone whose date went back resumes on
    /// the day it paused.
    public func resumeRun(on day: Day) throws {
        let changed = Stored.instant(now())
        try queue.write { database in
            try database.execute(
                sql: """
                    UPDATE program_pause SET resumed_on = MAX(?, paused_on), updated_at = MAX(?, created_at)
                    WHERE resumed_on IS NULL
                        AND run_id = (SELECT id FROM program_run WHERE ended_on IS NULL)
                    """,
                arguments: [day.iso, changed]
            )
        }
    }

    /// The pauses of the run with the id `runID`, in the order they began: by the day, then by when the row was
    /// made, then by id, so the answer is the same every time.
    static func pauses(ofRun runID: String, in database: Database) throws -> [ProgramPause] {
        let rows = try Row.fetchAll(
            database,
            sql: """
                SELECT paused_on, resumed_on FROM program_pause WHERE run_id = ?
                ORDER BY paused_on, created_at, id
                """,
            arguments: [runID]
        )
        return try rows.map { row in
            ProgramPause(pausedOn: try day(row["paused_on"]), resumedOn: try (row["resumed_on"] as String?).map(day))
        }
    }
}
