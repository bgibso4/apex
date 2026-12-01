import Foundation
import GRDB
import Training

/// The `workout`, `workout_set` and `workout_protocol` tables: every statement that reads or writes them. Each
/// write acts on the workout in progress (`finished_at IS NULL`), of which `workout_open` allows one, and which is
/// always of the run the app is on: ending a run, or starting the next, finishes it (`Store+ProgramRuns.swift`).
extension Store: WorkoutStorage {
    public func openWorkout() throws -> WorkoutRecord? {
        try queue.read { database in
            let row = try Row.fetchOne(
                database,
                sql: """
                    SELECT workout.id, week, session_id, started_at, started_zone, finished_at FROM workout
                    JOIN program_run AS run ON run.id = workout.run_id
                    WHERE finished_at IS NULL AND run.ended_on IS NULL
                    """)
            guard let row else { return nil }
            return try Self.workout(row, in: database, withWhatItHolds: true)
        }
    }

    /// Of the run the app is on. With none, or a workout in progress, nothing is written, and it throws: a tap on
    /// Start Workout that started nothing is never passed off as done.
    public func startWorkout(week: Int, sessionID: String, at moment: Date, in zone: TimeZone) throws {
        let made = Stored.instant(now())
        try write { database in
            try database.execute(
                sql: """
                    INSERT INTO workout (id, run_id, week, session_id, started_at, started_zone, created_at,
                        updated_at)
                    SELECT ?, id, ?, ?, ?, ?, ?, ? FROM program_run
                    WHERE ended_on IS NULL AND NOT EXISTS (SELECT 1 FROM workout WHERE finished_at IS NULL)
                    """,
                arguments: [
                    Stored.id(UUID()), week, sessionID, Stored.instant(moment), zone.identifier, made, made,
                ]
            )
            guard database.changesCount == 1 else { throw StoreError.notStarted }
        }
    }

    /// Keeps `values` in set `number` of `exerciseID`, logged or not, and leaves whether it is logged as it was.
    /// The set editor (the next pull request) joins it to `WorkoutStorage`; the fixtures write with it today.
    public func saveSet(exerciseID: Exercise.ID, number: Int, values: SetValues) throws {
        try put(exerciseID, number, values, logged: nil)
    }

    public func logSet(
        exerciseID: Exercise.ID, number: Int, values: SetValues, at moment: Date, in zone: TimeZone
    ) throws {
        try put(exerciseID, number, values, logged: (Stored.instant(moment), zone.identifier))
    }

    public func unlogSet(exerciseID: Exercise.ID, number: Int) throws {
        let changed = Stored.instant(now())
        try write { database in
            try database.execute(
                sql: """
                    UPDATE workout_set SET logged_at = NULL, logged_zone = NULL, rest_skipped = 0,
                        updated_at = MAX(?, created_at)
                    WHERE workout_id = (SELECT id FROM workout WHERE finished_at IS NULL)
                        AND exercise_id = ? AND set_number = ?
                    """,
                arguments: [changed, exerciseID, number]
            )
        }
    }

    /// The sets logged last: every one logged at the latest moment, so whichever of them the live workout counts
    /// the rest from (`LiveWorkout`), its rest is skipped.
    public func skipRest() throws {
        let changed = Stored.instant(now())
        try write { database in
            try database.execute(
                sql: """
                    UPDATE workout_set SET rest_skipped = 1, updated_at = MAX(?, created_at)
                    WHERE workout_id = (SELECT id FROM workout WHERE finished_at IS NULL)
                        AND logged_at = (
                            SELECT MAX(logged_at) FROM workout_set
                            WHERE workout_id = (SELECT id FROM workout WHERE finished_at IS NULL)
                        )
                    """,
                arguments: [changed]
            )
        }
    }

    /// Ticked again, it stays as it was.
    public func tick(_ tick: ProtocolTick, at moment: Date, in zone: TimeZone) throws {
        let made = Stored.instant(now())
        try write { database in
            try database.execute(
                sql: """
                    INSERT INTO workout_protocol (id, workout_id, part, name, ticked_at, ticked_zone, created_at,
                        updated_at)
                    SELECT ?, id, ?, ?, ?, ?, ?, ? FROM workout WHERE finished_at IS NULL
                    ON CONFLICT (workout_id, part, name) DO NOTHING
                    """,
                arguments: [
                    Stored.id(UUID()), tick.part.rawValue, tick.name, Stored.instant(moment), zone.identifier, made,
                    made,
                ]
            )
        }
    }

    public func untick(_ tick: ProtocolTick) throws {
        try write { database in
            try database.execute(
                sql: """
                    DELETE FROM workout_protocol
                    WHERE workout_id = (SELECT id FROM workout WHERE finished_at IS NULL) AND part = ? AND name = ?
                    """,
                arguments: [tick.part.rawValue, tick.name]
            )
        }
    }

    /// Never before it started: a phone whose clock went back finishes it at its start. Moments are written in
    /// one width, so the greater text is the later moment.
    public func finishWorkout(at moment: Date) throws {
        let changed = Stored.instant(now())
        try write { database in
            try database.execute(
                sql: """
                    UPDATE workout SET finished_at = MAX(?, started_at), updated_at = MAX(?, created_at)
                    WHERE finished_at IS NULL
                    """,
                arguments: [Stored.instant(moment), changed]
            )
        }
    }

    /// One transaction: the workout and every row of its own go, or none does.
    public func discardWorkout() throws {
        try write { database in
            for table in ["workout_set", "workout_protocol"] {
                try database.execute(
                    sql: "DELETE FROM \(table) WHERE workout_id = (SELECT id FROM workout WHERE finished_at IS NULL)")
            }
            try database.execute(sql: "DELETE FROM workout WHERE finished_at IS NULL")
        }
    }

    public func finishedWorkouts() throws -> [WorkoutRecord] {
        try queue.read { database in
            let rows = try Row.fetchAll(
                database,
                sql: """
                    SELECT workout.id, week, session_id, started_at, started_zone, finished_at FROM workout
                    JOIN program_run AS run ON run.id = workout.run_id
                    WHERE run.ended_on IS NULL AND finished_at IS NOT NULL
                    ORDER BY started_at, workout.id
                    """)
            return try rows.map { try Self.workout($0, in: database, withWhatItHolds: false) }
        }
    }

    /// Writes a set's numbers, and, when `logged` is given, its moment and zone; nil leaves whether it is logged
    /// as it was. One row a set: a second write changes it in place.
    private func put(
        _ exerciseID: Exercise.ID, _ number: Int, _ values: SetValues, logged: (moment: String, zone: String)?
    ) throws {
        let made = Stored.instant(now())
        try write { database in
            try database.execute(
                sql: """
                    INSERT INTO workout_set (id, workout_id, exercise_id, set_number, pounds, reps, seconds, meters,
                        logged_at, logged_zone, created_at, updated_at)
                    SELECT ?, id, ?, ?, ?, ?, ?, ?, ?, ?, ?, ? FROM workout WHERE finished_at IS NULL
                    ON CONFLICT (workout_id, exercise_id, set_number) DO UPDATE SET
                        pounds = excluded.pounds, reps = excluded.reps, seconds = excluded.seconds,
                        meters = excluded.meters,
                        logged_at = COALESCE(excluded.logged_at, logged_at),
                        logged_zone = COALESCE(excluded.logged_zone, logged_zone),
                        rest_skipped = CASE WHEN excluded.logged_at IS NULL THEN rest_skipped ELSE 0 END,
                        updated_at = MAX(excluded.updated_at, created_at)
                    """,
                arguments: [
                    Stored.id(UUID()), exerciseID, number, values.pounds, values.reps, values.seconds, values.meters,
                    logged?.moment, logged?.zone, made, made,
                ]
            )
        }
    }

    private static func workout(_ row: Row, in database: Database, withWhatItHolds: Bool) throws -> WorkoutRecord {
        let zoneName: String = row["started_zone"]
        guard let zone = TimeZone(identifier: zoneName) else { throw StoreError.notATimeZone(zoneName) }
        let id: String = row["id"]
        return WorkoutRecord(
            week: row["week"],
            sessionID: row["session_id"],
            startedAt: try Stored.date(row["started_at"]),
            zone: zone,
            finishedAt: try (row["finished_at"] as String?).map(Stored.date),
            sets: withWhatItHolds ? try sets(ofWorkout: id, in: database) : [],
            ticked: withWhatItHolds ? try ticks(ofWorkout: id, in: database) : []
        )
    }

    private static func sets(ofWorkout id: String, in database: Database) throws -> [LoggedSet] {
        let rows = try Row.fetchAll(
            database,
            sql: """
                SELECT exercise_id, set_number, pounds, reps, seconds, meters, logged_at, rest_skipped
                FROM workout_set WHERE workout_id = ? ORDER BY exercise_id, set_number
                """,
            arguments: [id]
        )
        return try rows.map { row in
            LoggedSet(
                exerciseID: row["exercise_id"],
                number: row["set_number"],
                values: SetValues(
                    pounds: row["pounds"], reps: row["reps"], seconds: row["seconds"], meters: row["meters"]),
                loggedAt: try (row["logged_at"] as String?).map(Stored.date),
                restSkipped: row["rest_skipped"] as Int == 1
            )
        }
    }

    private static func ticks(ofWorkout id: String, in database: Database) throws -> Set<ProtocolTick> {
        let rows = try Row.fetchAll(
            database, sql: "SELECT part, name FROM workout_protocol WHERE workout_id = ?", arguments: [id])
        return Set(
            rows.compactMap { row in
                ProtocolPart(rawValue: row["part"]).map { ProtocolTick($0, row["name"]) }
            })
    }
}
