import Core
import Foundation
import GRDB
import Training

/// The `logged_run` table: the runs Ben logs by hand on the Run tab (`RunLogStorage`).
extension Store: RunLogStorage {
    public func loggedRuns() throws -> [LoggedRun] {
        try queue.read { database in
            try Row.fetchAll(
                database,
                sql: """
                    SELECT id, ran_on, meters, seconds, place, intervals, pain_during, pain_after, rpe, note
                    FROM logged_run
                    ORDER BY ran_on DESC, created_at DESC, id DESC
                    """
            ).map(Self.loggedRun)
        }
    }

    public func saveRun(_ run: LoggedRun) throws {
        let changed = Stored.instant(now())
        try write { database in try Self.insert(run, changed: changed, in: database) }
    }

    /// Writes `run`, or changes the one kept with its id: what Log a run, Edit run and the import write.
    static func insert(_ run: LoggedRun, changed: String, in database: Database) throws {
        try database.execute(
            sql: """
                INSERT INTO logged_run (
                    id, ran_on, meters, seconds, place, intervals, pain_during, pain_after, rpe, note,
                    created_at, updated_at
                ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                ON CONFLICT (id) DO UPDATE SET
                    ran_on = excluded.ran_on, meters = excluded.meters, seconds = excluded.seconds,
                    place = excluded.place, intervals = excluded.intervals,
                    pain_during = excluded.pain_during, pain_after = excluded.pain_after, rpe = excluded.rpe,
                    note = excluded.note, updated_at = MAX(excluded.updated_at, created_at)
                """,
            arguments: [
                Stored.id(run.id), run.day.iso, run.meters, run.seconds, run.place.rawValue, run.hasIntervals,
                run.painDuring, run.painAfter, run.rpe, run.note, changed, changed,
            ])
    }

    public func deleteRun(_ id: UUID) throws {
        try write { database in
            try database.execute(sql: "DELETE FROM logged_run WHERE id = ?", arguments: [Stored.id(id)])
        }
    }

    private static func loggedRun(_ row: Row) throws -> LoggedRun {
        let place: String = row["place"]
        guard let kept = LoggedRun.Place(rawValue: place) else { throw StoreError.notAPlace(place) }
        return LoggedRun(
            id: try Stored.uuid(row["id"]),
            day: try day(row["ran_on"]),
            meters: row["meters"],
            seconds: row["seconds"],
            place: kept,
            hasIntervals: row["intervals"],
            painDuring: row["pain_during"],
            painAfter: row["pain_after"],
            rpe: row["rpe"],
            note: row["note"]
        )
    }
}
