import Core
import Foundation
import GRDB
import Training

/// Bringing the old records over (segment 11, `docs/plans/2026-12-02-old-records.md`): the only code that knows the
/// old app's SQL. A copy of its file is read on a second connection, and the file itself is never opened; what fits
/// (`CarryOver`) is written in one transaction, into an empty database only.
extension Store: OldRecordsImport {
    public func bringOver(from file: URL, zone: TimeZone) throws -> CarryOverReport {
        let old = try Self.oldRecords(at: file)
        let moment = now()
        let carried = CarryOver(old, zone: zone, importedAt: moment)
        let made = Stored.instant(moment)
        let saved = try write { database in
            guard try !Self.holdsRecords(database) else { throw StoreError.notEmpty }
            // Before the workouts, whose sets name them.
            for exercise in carried.added {
                try Self.insert(exercise.fields, id: exercise.id, changed: made, in: database)
            }
            for run in carried.runs { try Self.insert(run, made: made, in: database) }
            for workout in carried.withoutProgram { try Self.insert(workout, of: nil, made: made, in: database) }
            for run in carried.loggedRuns { try Self.insert(run, changed: made, in: database) }
            // After the added exercises, which a link may name.
            for link in carried.links { try Self.insert(link, changed: made, in: database) }
            for (liftID, pounds) in carried.estimatedMaxes.sorted(by: { $0.key < $1.key }) {
                try database.execute(
                    sql:
                        "INSERT INTO estimated_max (id, lift_id, pounds, created_at, updated_at) VALUES (?, ?, ?, ?, ?)",
                    arguments: [Stored.id(UUID()), liftID, pounds, made, made])
            }
            // WHOOP may have saved days already (a day is not a record): those stay, and the old one is counted.
            return try carried.healthDays.count { try !Self.insertIfNone($0, made: made, in: database) }
        }
        return carried.report.keepingSaved(saved)
    }

    /// Whether this database holds any record: the one rule for whether the old records may still come over, both
    /// where they are offered and in the import's own refusal.
    public func holdsRecords() throws -> Bool {
        try queue.read(Self.holdsRecords)
    }

    /// A row in any table but `setting` and `health_day`: a setting (the units) is not a record, and the import goes
    /// into a database that holds one. Nor is a day of health numbers (Ben, 2026-12-09): WHOOP's sign-in outlives
    /// the app in the Keychain, so its first update after a reinstall would otherwise close the import and hide
    /// Welcome back for good.
    private static func holdsRecords(_ database: Database) throws -> Bool {
        try tables(in: database).filter { !notRecords.contains($0) }.contains {
            try Bool.fetchOne(database, sql: "SELECT EXISTS (SELECT 1 FROM \($0.quotedDatabaseIdentifier))") == true
        }
    }

    /// The tables whose rows are not records.
    private static let notRecords: Set<String> = ["setting", "health_day"]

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

    /// A workout of the run `runID`, or of none: one without a program.
    private static func insert(_ workout: WorkoutRecord, of runID: String?, made: String, in database: Database) throws
    {
        let id = Stored.id(UUID())
        let finished = Stored.instant(workout.finishedAt ?? workout.startedAt)
        try database.execute(
            sql: """
                INSERT INTO workout (id, run_id, week, session_id, started_at, started_zone, finished_at, created_at,
                    updated_at)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
                """,
            arguments: [
                // A run's workout has its session, one without a program has neither: the table's check refuses a mix.
                id, runID, workout.place?.week, workout.place?.sessionID, Stored.instant(workout.startedAt),
                workout.zone.identifier,
                finished, made,
                made,
            ])
        // What goes with a workout is written by the statements Edit session writes it with
        // (`Store+SessionDetail.swift`, `Store+Notes.swift`). A protocol is ticked at the workout's end, as one ticked
        // in Edit session is: the old app kept no moment for a tick.
        try replaceSets(of: id, with: workout.sets, changed: made, in: database)
        try replaceRatings(of: id, with: workout.ratings, changed: made, in: database)
        try replaceTicks(
            of: id, with: workout.ticked, at: workout.finishedAt ?? workout.startedAt, changed: made, in: database)
        try replaceNotes(of: id, with: workout.notes, changed: made, in: database)
        // The old app's Add exercise (`Fitting.added`): what the live one writes, made when its first set was logged,
        // so the read's order (`created_at`) is the order they were first done. The fit makes only adds, each with
        // its plan.
        for change in workout.changes {
            guard let plan = change.plan else { preconditionFailure("The fit made a change that is not an add") }
            let first = workout.sets.filter { $0.exerciseID == change.exerciseID }.compactMap(\.loggedAt).min()
            try insertAdd(
                change.exerciseID, plan: plan, to: id, at: first.map(Stored.instant) ?? finished, in: database)
        }
        try insertAnswers(of: workout, workoutID: id, made: made, in: database)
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
                    INSERT INTO workout_progression (id, workout_id, exercise_id, direction, pounds, seconds, taken,
                        created_at, updated_at)
                    VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
                    """,
                arguments: [
                    Stored.id(UUID()), id, exerciseID, answer.offer.direction.rawValue, answer.offer.target.pounds,
                    answer.offer.target.seconds, answer.taken, made, made,
                ])
        }
    }

    /// The old app's tables with no home here, counted.
    private static let unhomedTables = [
        "weekly_checkins", "personal_records",
    ]

    /// Reads a copy of the old app's file on a connection of its own. A copy, in a folder of its own:
    /// the old app's file is in WAL mode, and SQLite opens one only where it can make the files it keeps beside it,
    /// which a file picked in Files never has, and which would leave files beside Ben's backup. A file of another
    /// version, or none, is refused before a row is read.
    private static func oldRecords(at file: URL) throws -> OldRecords {
        let folder = FileManager.default.temporaryDirectory.appending(path: "apex-old-records-\(UUID().uuidString)")
        defer {
            // try?: the folder holds only the copy, made here; one left behind is the system's to clear.
            try? FileManager.default.removeItem(at: folder)
        }
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let copy = folder.appending(path: "old.db")
        try FileManager.default.copyItem(at: file, to: copy)
        // Not read only: a WAL file is opened only by a connection that may make its side files, even beside a copy.
        // The copy is the import's own and is only read; the old app's file is never opened.
        let queue = try DatabaseQueue(path: copy.path)
        defer {
            // try?: the copy was only read, and goes with its folder.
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
                exercises: try oldExercises(in: database),
                runLogs: try oldRunLogs(in: database),
                resources: try oldResources(in: database),
                dailyHealth: try oldDailyHealth(in: database),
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

    private static func oldExercises(in database: Database) throws -> [OldRecords.LibraryExercise] {
        try Row.fetchAll(
            database,
            sql: """
                SELECT id, name, type, muscle_groups, weight_increment FROM exercises
                """
        ).map {
            OldRecords.LibraryExercise(
                id: $0["id"],
                name: $0["name"],
                type: $0["type"],
                muscleGroups: $0["muscle_groups"],
                weightIncrement: $0["weight_increment"])
        }
    }

    private static func oldRunLogs(in database: Database) throws -> [OldRecords.RunLog] {
        try Row.fetchAll(
            database,
            sql: """
                SELECT date, duration_min, distance, pain_level, pain_level_24h, notes,
                    COALESCE(included_pickups, 0) AS included_pickups, session_id, COALESCE(is_sample, 0) AS is_sample
                FROM run_logs
                """
        ).map {
            OldRecords.RunLog(
                date: $0["date"],
                minutes: $0["duration_min"],
                miles: $0["distance"],
                pain: $0["pain_level"],
                painNextDay: $0["pain_level_24h"],
                notes: $0["notes"],
                pickups: $0["included_pickups"],
                sessionID: $0["session_id"],
                isSample: $0["is_sample"])
        }
    }

    private static func oldDailyHealth(in database: Database) throws -> [OldRecords.DailyHealth] {
        try Row.fetchAll(
            database,
            sql: """
                SELECT date, source, recovery_score, sleep_score, strain_score, hrv_rmssd, resting_hr,
                    sleep_duration_min, spo2, skin_temp_celsius, respiratory_rate
                FROM daily_health
                """
        ).map {
            OldRecords.DailyHealth(
                date: $0["date"],
                source: $0["source"],
                recovery: $0["recovery_score"],
                sleep: $0["sleep_score"],
                strain: $0["strain_score"],
                hrv: $0["hrv_rmssd"],
                restingHeartRate: $0["resting_hr"],
                // Minutes the old app wrote as a fraction are whole here; one no Int holds is none.
                minutesAsleep: ($0["sleep_duration_min"] as Double?).flatMap { Int(exactly: $0.rounded()) },
                spo2: $0["spo2"],
                skinTemperature: $0["skin_temp_celsius"],
                breathingRate: $0["respiratory_rate"])
        }
    }

    private static func oldResources(in database: Database) throws -> [OldRecords.Resource] {
        try Row.fetchAll(database, sql: "SELECT exercise_id, label, url, created_at FROM exercise_resources").map {
            OldRecords.Resource(
                exerciseID: $0["exercise_id"], label: $0["label"], url: $0["url"], createdAt: $0["created_at"])
        }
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
                // A count of reps the old app wrote as a fraction is a whole number here.
                reps: ($0["actual_reps"] as Double?).flatMap { Int(exactly: $0.rounded()) },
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
