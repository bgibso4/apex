import Foundation
import GRDB
import Training

/// The `workout`, `workout_set`, `workout_protocol`, `workout_exercise` and `workout_timer` tables (and, for a
/// change to an exercise's sets or rating, its answer in `workout_progression`: `Store+Progressions.swift`; for a set
/// logged, its reason in `workout_skip_reason`: `Store+SkipReasons.swift`): every statement that reads or writes them. Each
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

    /// One transaction: every set given is kept, or none is. With no workout in progress nothing is kept, and it
    /// throws: a change never passed off as kept.
    public func saveSets(exerciseID: Exercise.ID, _ values: [Int: SetValues]) throws {
        try write { database in
            for (number, set) in values.sorted(by: { $0.key < $1.key }) {
                try put(exerciseID, number, set, logged: nil, in: database)
                guard database.changesCount == 1 else { throw StoreError.noWorkout }
            }
            try Self.forgetAnswer(of: exerciseID, in: database)
        }
    }

    /// One row an exercise a workout: rated again, it is changed in place. With no workout in progress it throws.
    public func rate(exerciseID: Exercise.ID, rpe: Int?) throws {
        let made = Stored.instant(now())
        try write { database in
            try database.execute(
                sql: """
                    INSERT INTO workout_exercise (id, workout_id, exercise_id, rpe, created_at, updated_at)
                    SELECT ?, id, ?, ?, ?, ? FROM workout WHERE finished_at IS NULL
                    ON CONFLICT (workout_id, exercise_id) DO UPDATE SET
                        rpe = excluded.rpe, updated_at = MAX(excluded.updated_at, created_at)
                    """,
                arguments: [Stored.id(UUID()), exerciseID, rpe, made, made]
            )
            guard database.changesCount == 1 else { throw StoreError.noWorkout }
            try Self.forgetAnswer(of: exerciseID, in: database)
        }
    }

    /// The set's timer, when it is the one running, stops in the same transaction: a kill never finds the set
    /// logged and still running.
    public func logSet(
        exerciseID: Exercise.ID, number: Int, values: SetValues, at moment: Date, in zone: TimeZone
    ) throws {
        try write { database in
            try put(exerciseID, number, values, logged: (Stored.instant(moment), zone.identifier), in: database)
            try database.execute(
                sql: """
                    DELETE FROM workout_timer
                    WHERE workout_id = (SELECT id FROM workout WHERE finished_at IS NULL)
                        AND exercise_id = ? AND set_number = ?
                    """,
                arguments: [exerciseID, number]
            )
            try Self.forgetAnswer(of: exerciseID, in: database)
            try Self.forgetSkipReason(of: exerciseID, in: database)
        }
    }

    /// With no workout in progress, or a set already running, nothing starts, and it throws: a ▶ that started
    /// nothing is never passed off as running. The set's numbers are kept in the same write, so a Finish before
    /// it is logged knows its set time (`stopTimers`).
    public func startTimer(
        exerciseID: Exercise.ID, number: Int, values: SetValues, at moment: Date, in zone: TimeZone
    ) throws {
        let made = Stored.instant(now())
        try write { database in
            guard
                let workoutID = try String.fetchOne(database, sql: "SELECT id FROM workout WHERE finished_at IS NULL")
            else { throw StoreError.noWorkout }
            try database.execute(
                sql: """
                    INSERT INTO workout_timer (id, workout_id, exercise_id, set_number, started_at, started_zone,
                        created_at, updated_at)
                    SELECT ?, ?, ?, ?, ?, ?, ?, ?
                    WHERE NOT EXISTS (SELECT 1 FROM workout_timer WHERE workout_id = ?)
                    """,
                arguments: [
                    Stored.id(UUID()), workoutID, exerciseID, number, Stored.instant(moment), zone.identifier, made,
                    made, workoutID,
                ]
            )
            guard database.changesCount == 1 else { throw StoreError.timerRunning }
            try put(exerciseID, number, values, logged: nil, in: database)
        }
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
            try Self.forgetAnswer(of: exerciseID, in: database)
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
    /// A set still running is logged with it, with the seconds done by `moment` (`stopTimers`).
    public func finishWorkout(at moment: Date) throws {
        let changed = Stored.instant(now())
        try write { database in
            try Self.stopTimers(at: moment, in: database)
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
            try Self.removeWorkouts(where: "finished_at IS NULL", in: database)
        }
    }

    /// The finished one of the run the app is on: a session of a week is done once (`workout_session`).
    public func deleteWorkout(week: Int, sessionID: String) throws {
        try write { database in
            try Self.removeWorkouts(
                where: """
                    finished_at IS NOT NULL AND week = ? AND session_id = ?
                    AND run_id = (SELECT id FROM program_run WHERE ended_on IS NULL)
                    """,
                arguments: [week, sessionID],
                in: database
            )
        }
    }

    /// Removes the workouts `condition` picks out, and every row of their own, in the caller's transaction.
    private static func removeWorkouts(
        where condition: String, arguments: StatementArguments = [], in database: Database
    ) throws {
        let picked = "SELECT id FROM workout WHERE \(condition)"
        for table in [
            "workout_set", "workout_protocol", "workout_exercise", "workout_timer", "workout_progression",
            "workout_skip_reason",
        ] {
            try database.execute(sql: "DELETE FROM \(table) WHERE workout_id IN (\(picked))", arguments: arguments)
        }
        try database.execute(sql: "DELETE FROM workout WHERE id IN (\(picked))", arguments: arguments)
    }

    /// Stops the set running in the workout in progress, in the caller's transaction, as it is finished: logged
    /// with the whole seconds done by `moment`, at that moment, in the zone ▶ was pressed in, by the rule ■ follows
    /// (`LiveWorkout.Running.secondsDone`: at least 1, never more than its set time; one that had run out is logged
    /// at the moment it ran out). A timer whose set holds no set time (one started before ▶ kept its numbers) goes,
    /// logging nothing. Issue 152, item 17: Ben, "a half-done set should be saved".
    static func stopTimers(at moment: Date, in database: Database) throws {
        let open = "SELECT id FROM workout WHERE finished_at IS NULL"
        let row = try Row.fetchOne(
            database,
            sql: """
                SELECT timer.exercise_id, timer.set_number, timer.started_at, timer.started_zone, workout_set.seconds
                FROM workout_timer AS timer
                JOIN workout_set ON workout_set.workout_id = timer.workout_id
                    AND workout_set.exercise_id = timer.exercise_id AND workout_set.set_number = timer.set_number
                WHERE timer.workout_id IN (\(open)) AND workout_set.logged_at IS NULL
                    AND workout_set.seconds > 0
                """)
        if let row {
            let seconds: Int = row["seconds"]
            let started = try Stored.date(row["started_at"])
            let running = LiveWorkout.Running(
                exerciseID: row["exercise_id"],
                number: row["set_number"],
                seconds: seconds,
                endsAt: started.addingTimeInterval(TimeInterval(seconds)))
            let stopped = running.stopped(at: moment)
            try database.execute(
                sql: """
                    UPDATE workout_set SET seconds = ?, logged_at = ?, logged_zone = ?, rest_skipped = 0,
                        updated_at = MAX(?, created_at)
                    WHERE workout_id IN (\(open)) AND exercise_id = ? AND set_number = ?
                    """,
                arguments: [
                    stopped.seconds, Stored.instant(stopped.moment), row["started_zone"] as String,
                    Stored.instant(stopped.moment), running.exerciseID, running.number,
                ]
            )
        }
        try database.execute(sql: "DELETE FROM workout_timer WHERE workout_id IN (\(open))")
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
        _ exerciseID: Exercise.ID,
        _ number: Int,
        _ values: SetValues,
        logged: (moment: String, zone: String)?,
        in database: Database
    ) throws {
        let made = Stored.instant(now())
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
            ticked: withWhatItHolds ? try ticks(ofWorkout: id, in: database) : [],
            ratings: withWhatItHolds ? try ratings(ofWorkout: id, in: database) : [:],
            timer: withWhatItHolds ? try timer(ofWorkout: id, in: database) : nil,
            answers: withWhatItHolds ? try answers(ofWorkout: id, in: database) : [:],
            skipReasons: withWhatItHolds ? try skipReasons(ofWorkout: id, in: database) : [:]
        )
    }

    private static func timer(ofWorkout id: String, in database: Database) throws -> WorkoutTimer? {
        let row = try Row.fetchOne(
            database,
            sql: "SELECT exercise_id, set_number, started_at FROM workout_timer WHERE workout_id = ?",
            arguments: [id])
        return try row.map { row in
            WorkoutTimer(
                exerciseID: row["exercise_id"],
                number: row["set_number"],
                startedAt: try Stored.date(row["started_at"])
            )
        }
    }

    static func sets(ofWorkout id: String, in database: Database) throws -> [LoggedSet] {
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

    private static func ratings(ofWorkout id: String, in database: Database) throws -> [Exercise.ID: Int] {
        let rows = try Row.fetchAll(
            database,
            sql: "SELECT exercise_id, rpe FROM workout_exercise WHERE workout_id = ? AND rpe IS NOT NULL",
            arguments: [id])
        return Dictionary(uniqueKeysWithValues: rows.map { ($0["exercise_id"], $0["rpe"]) })
    }
}
