import Core
import Foundation
import GRDB
import Training

/// Bringing the old records over (segment 11, `docs/plans/2026-12-02-old-records.md`): the only code that knows the
/// old app's SQL. Its file is read on a second connection, read only, and never changed; what fits
/// (`CarryOver`) is written in one transaction, into an empty database only.
extension Store: OldRecordsImport {
    public func bringOver(from file: URL, zone: TimeZone) throws -> CarryOverReport {
        let old = try Self.oldRecords(at: file)
        let carried = CarryOver(old, zone: zone)
        let made = Stored.instant(now())
        try write { database in
            let anyRow = try Self.tables(in: database).contains {
                try Bool.fetchOne(database, sql: "SELECT EXISTS (SELECT 1 FROM \($0.quotedDatabaseIdentifier))") == true
            }
            guard !anyRow else { throw StoreError.notEmpty }
            for run in carried.runs { try Self.insert(run, made: made, in: database) }
            for (liftID, pounds) in carried.estimatedMaxes.sorted(by: { $0.key < $1.key }) {
                try database.execute(
                    sql:
                        "INSERT INTO estimated_max (id, lift_id, pounds, created_at, updated_at) VALUES (?, ?, ?, ?, ?)",
                    arguments: [Stored.id(UUID()), liftID, pounds, made, made])
            }
        }
        return carried.report
    }

    /// Every table of this database's own: what is emptied, and what must be empty before the old records come over.
    static func tables(in database: Database) throws -> [String] {
        try String.fetchAll(
            database,
            sql: """
                SELECT name FROM sqlite_master
                WHERE type = 'table' AND name NOT LIKE 'sqlite_%' AND name NOT LIKE 'grdb_%'
                """)
    }

    private static func insert(_ run: CarryOver.Run, made: String, in database: Database) throws {
        let runID = Stored.id(UUID())
        try database.execute(
            sql: """
                INSERT INTO program_run (id, program_id, started_on, ended_on, created_at, updated_at)
                VALUES (?, ?, ?, ?, ?, ?)
                """,
            arguments: [
                runID, run.programID, run.startedOn.iso, run.endedOn?.iso, made, made,
            ])
        for workout in run.workouts { try insert(workout, of: runID, made: made, in: database) }
    }

    private static func insert(_ workout: WorkoutRecord, of runID: String, made: String, in database: Database) throws {
        let id = Stored.id(UUID())
        let zone = workout.zone.identifier
        let finished = Stored.instant(workout.finishedAt ?? workout.startedAt)
        try database.execute(
            sql: """
                INSERT INTO workout (id, run_id, week, session_id, started_at, started_zone, finished_at, created_at,
                    updated_at)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
                """,
            arguments: [
                id, runID, workout.week, workout.sessionID, Stored.instant(workout.startedAt), zone, finished, made,
                made,
            ])
        try insertSets(of: workout, workoutID: id, made: made, in: database)
        try insertRatings(of: workout, workoutID: id, made: made, in: database)
        try insertTicks(of: workout, workoutID: id, finished: finished, made: made, in: database)
        try insertNotes(of: workout, workoutID: id, made: made, in: database)
        try insertAnswers(of: workout, workoutID: id, made: made, in: database)
    }

    private static func insertSets(
        of workout: WorkoutRecord,
        workoutID id: String,
        made: String,
        in database: Database
    ) throws {
        let zone = workout.zone.identifier
        for set in workout.sets {
            try database.execute(
                sql: """
                    INSERT INTO workout_set (id, workout_id, exercise_id, set_number, pounds, reps, seconds, meters,
                        logged_at, logged_zone, created_at, updated_at)
                    VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                    """,
                arguments: [
                    Stored.id(UUID()), id, set.exerciseID, set.number, set.values.pounds, set.values.reps,
                    set.values.seconds, set.values.meters, set.loggedAt.map(Stored.instant), zone, made, made,
                ])
        }
    }

    private static func insertRatings(
        of workout: WorkoutRecord,
        workoutID id: String,
        made: String,
        in database: Database
    ) throws {
        for (exerciseID, rpe) in workout.ratings {
            try database.execute(
                sql: """
                    INSERT INTO workout_exercise (id, workout_id, exercise_id, rpe, created_at, updated_at)
                    VALUES (?, ?, ?, ?, ?, ?)
                    """,
                arguments: [Stored.id(UUID()), id, exerciseID, rpe, made, made])
        }
    }

    /// The old app kept no moment for a tick: a warm-up is ticked as the workout starts, the rest as it ends.
    private static func insertTicks(
        of workout: WorkoutRecord,
        workoutID id: String,
        finished: String,
        made: String,
        in database: Database
    ) throws {
        let zone = workout.zone.identifier
        for tick in workout.ticked {
            try database.execute(
                sql: """
                    INSERT INTO workout_protocol (id, workout_id, part, name, ticked_at, ticked_zone, created_at,
                        updated_at)
                    VALUES (?, ?, ?, ?, ?, ?, ?, ?)
                    """,
                arguments: [
                    Stored.id(UUID()), id, tick.part.rawValue, tick.name,
                    tick.part == .warmUp ? Stored.instant(workout.startedAt) : finished, zone, made, made,
                ])
        }
    }

    private static func insertNotes(
        of workout: WorkoutRecord,
        workoutID id: String,
        made: String,
        in database: Database
    ) throws {
        for (exerciseID, text) in workout.notes.texts {
            try database.execute(
                sql: """
                    INSERT INTO workout_note (id, workout_id, exercise_id, text, created_at, updated_at)
                    VALUES (?, ?, ?, ?, ?, ?)
                    """,
                arguments: [Stored.id(UUID()), id, exerciseID, text, made, made])
        }
    }

    private static func insertAnswers(
        of workout: WorkoutRecord,
        workoutID id: String,
        made: String,
        in database: Database
    ) throws {
        for (exerciseID, answer) in workout.answers {
            try database.execute(
                sql: """
                    INSERT INTO workout_progression (id, workout_id, exercise_id, direction, pounds, taken, created_at,
                        updated_at)
                    VALUES (?, ?, ?, ?, ?, ?, ?, ?)
                    """,
                arguments: [
                    Stored.id(UUID()), id, exerciseID, answer.offer.direction.rawValue, answer.offer.pounds,
                    answer.taken, made, made,
                ])
        }
    }

    /// The old app's tables with no home here, counted.
    private static let unhomedTables = [
        "run_logs", "weekly_checkins", "daily_health", "exercise_resources", "exercises", "personal_records",
    ]

    /// Reads the old app's file on a connection of its own, read only. A file of another version, or none, is
    /// refused before a row is read.
    private static func oldRecords(at file: URL) throws -> OldRecords {
        var configuration = Configuration()
        configuration.readonly = true
        let queue = try DatabaseQueue(path: file.path, configuration: configuration)
        defer {
            // try?: the file was only read; a close that fails changes nothing in it or here.
            try? queue.close()
        }
        return try queue.read { database in
            let version =
                try database.tableExists("schema_info")
                ? try String.fetchOne(database, sql: "SELECT value FROM schema_info WHERE key = 'schema_version'")
                : nil
            guard version == "17" else { throw StoreError.notTheOldApp(version ?? "none") }
            let unhomed = try unhomedRows(in: database)
            return OldRecords(
                programs: try oldPrograms(in: database),
                sessions: try oldSessions(in: database),
                sets: try oldSets(in: database),
                protocols: try oldProtocols(in: database),
                exerciseNotes: try oldExerciseNotes(in: database),
                adjustments: try oldAdjustments(in: database),
                unhomed: unhomed)
        }
    }

    private static func unhomedRows(in database: Database) throws -> [String: Int] {
        var unhomed: [String: Int] = [:]
        for table in unhomedTables {
            let count = try Int.fetchOne(database, sql: "SELECT COUNT(*) FROM \(table)") ?? 0
            if count > 0 { unhomed[table] = count }
        }
        return unhomed
    }

    private static func oldPrograms(in database: Database) throws -> [OldRecords.Program] {
        try Row.fetchAll(
            database,
            sql: """
                SELECT id, bundled_id, name, status, activated_date, completed_date, one_rm_values,
                    COALESCE(is_sample, 0) AS is_sample
                FROM programs
                """
        ).map {
            OldRecords.Program(
                id: $0["id"],
                bundledID: $0["bundled_id"],
                name: $0["name"],
                status: $0["status"],
                activatedOn: $0["activated_date"],
                completedOn: $0["completed_date"],
                oneRepMaxes: $0["one_rm_values"],
                isSample: $0["is_sample"])
        }
    }

    private static func oldSessions(in database: Database) throws -> [OldRecords.Session] {
        try Row.fetchAll(
            database,
            sql: """
                SELECT id, program_id, week_number, day_template_id, date, notes, started_at, completed_at,
                    COALESCE(is_sample, 0) AS is_sample
                FROM sessions
                """
        ).map {
            OldRecords.Session(
                id: $0["id"],
                programID: $0["program_id"],
                week: $0["week_number"],
                dayTemplateID: $0["day_template_id"],
                date: $0["date"],
                notes: $0["notes"],
                startedAt: $0["started_at"],
                completedAt: $0["completed_at"],
                isSample: $0["is_sample"])
        }
    }

    private static func oldSets(in database: Database) throws -> [OldRecords.SetLog] {
        try Row.fetchAll(
            database,
            sql: """
                SELECT session_id, exercise_id, set_number, actual_weight, actual_reps, actual_distance,
                    COALESCE(actual_duration, actual_time) AS seconds, rpe, status, timestamp,
                    COALESCE(is_sample, 0) AS is_sample
                FROM set_logs
                """
        ).map {
            OldRecords.SetLog(
                sessionID: $0["session_id"],
                exerciseID: $0["exercise_id"],
                number: $0["set_number"],
                pounds: $0["actual_weight"],
                reps: $0["actual_reps"],
                meters: $0["actual_distance"],
                seconds: $0["seconds"],
                rpe: $0["rpe"],
                status: $0["status"],
                loggedAt: $0["timestamp"],
                isSample: $0["is_sample"])
        }
    }

    private static func oldProtocols(in database: Database) throws -> [OldRecords.ProtocolRow] {
        try Row.fetchAll(
            database,
            sql: """
                SELECT session_id, type, protocol_name, COALESCE(completed, 0) AS completed,
                    COALESCE(is_sample, 0) AS is_sample
                FROM session_protocols
                """
        ).map {
            OldRecords.ProtocolRow(
                sessionID: $0["session_id"],
                type: $0["type"],
                name: $0["protocol_name"],
                completed: $0["completed"],
                isSample: $0["is_sample"])
        }
    }

    private static func oldExerciseNotes(in database: Database) throws -> [OldRecords.ExerciseNote] {
        try Row.fetchAll(
            database,
            sql: "SELECT session_id, exercise_id, note, COALESCE(is_sample, 0) AS is_sample FROM exercise_notes"
        ).map {
            OldRecords.ExerciseNote(
                sessionID: $0["session_id"],
                exerciseID: $0["exercise_id"],
                text: $0["note"],
                isSample: $0["is_sample"])
        }
    }

    private static func oldAdjustments(in database: Database) throws -> [OldRecords.Adjustment] {
        try Row.fetchAll(
            database,
            sql: "SELECT session_id, exercise_id, new_weight, reason, created_at FROM weight_adjustments"
        ).map {
            OldRecords.Adjustment(
                sessionID: $0["session_id"],
                exerciseID: $0["exercise_id"],
                newPounds: $0["new_weight"],
                reason: $0["reason"],
                createdAt: $0["created_at"])
        }
    }
}
