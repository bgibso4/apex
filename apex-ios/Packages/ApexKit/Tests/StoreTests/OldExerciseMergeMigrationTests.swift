import Foundation
import GRDB
import Testing
import Training

@testable import Store

/// Migration `v30` on a database as the old records' import left Ben's (catalogue step 5; the old-data answer,
/// 2026-12-23, "Ben's rulings"): the six old exercises it added, by name, become the built-ins he ruled they are.
/// Every set is kept, none twice; the Curls sets with no weight take 35 lb; an exercise he added himself is left
/// alone. Rows written by hand, shaped as the import writes them: none of his own data.
struct OldExerciseMergeMigrationTests {
    private static let made = "2026-12-20T14:03:27.123Z"
    private static let run = "00000000-0000-4000-8000-000000000001"
    private static let loose = "00000000-0000-4000-8000-000000000002"
    private static let program = "00000000-0000-4000-8000-000000000003"
    private static let curls = "00000000-0000-4000-8000-0000000000a1"
    private static let tricepWork = "00000000-0000-4000-8000-0000000000a2"
    private static let custom = "00000000-0000-4000-8000-0000000000a3"
    private static let legExtension = "00000000-0000-4000-8000-0000000000a4"
    private static let jumpLunges = "00000000-0000-4000-8000-0000000000a5"
    private static let latMachine = "00000000-0000-4000-8000-0000000000a6"
    private static let hisOwn = "00000000-0000-4000-8000-0000000000a7"

    @Test func everySetLandsOnItsBuiltInAndNoneIsLostOrDoubled() throws {
        let queue = try Self.importedAsBens()
        let before = try queue.read(Self.sets)

        try Migrations.migrator.migrate(queue)

        let after = try queue.read(Self.sets)
        #expect(after.count == before.count)
        #expect(Set(after.map(\.id)) == Set(before.map(\.id)))
        let places = Dictionary(grouping: after) { "\($0.workout.suffix(1)) \($0.exercise)" }.mapValues {
            $0.map(\.number).sorted()
        }
        #expect(
            places == [
                "2 db-curls": [1, 2], "2 dips": [1, 2, 3], "2 hip-adduction": [1, 2, 3, 4],
                "3 leg-extension": [1, 2, 3], "3 jump-lunge": [1, 2, 3], "3 lat-pulldown-machine": [1, 2, 3],
                "3 \(Self.hisOwn)": [1],
            ])
        #expect(try queue.read { try Row.fetchAll($0, sql: "PRAGMA foreign_key_check") }.isEmpty)
    }

    /// The hip adduction already in that workout keeps set 1; the Custom Exercise's three follow it, in order.
    @Test func aBuiltInAlreadyInTheWorkoutKeepsItsSetsAndTheMergedFollow() throws {
        let queue = try Self.importedAsBens()

        try Migrations.migrator.migrate(queue)

        let hipAdduction = try queue.read(Self.sets).filter { $0.exercise == "hip-adduction" }
            .sorted { $0.number < $1.number }
        #expect(hipAdduction.map { String($0.id.suffix(3)) } == ["300", "301", "302", "303"])
        #expect(hipAdduction.map(\.pounds) == [90, 110, 110, 110])
    }

    @Test func onlyTheCurlsWithNoWeightTake35Pounds() throws {
        let queue = try Self.importedAsBens()

        try Migrations.migrator.migrate(queue)

        let pounds = Dictionary(grouping: try queue.read(Self.sets)) { $0.exercise }.mapValues { $0.map(\.pounds) }
        #expect(pounds["db-curls"] == [35, 35])
        #expect(pounds["dips"] == [nil, nil, nil])
        #expect(pounds["jump-lunge"] == [nil, nil, nil])
        #expect(pounds[Self.hisOwn] == [0])
    }

    /// The six go from the exercises; his own stays. What pointed at them points at the built-in, and where the
    /// workout already had the built-in's (its add, its RPE), that one stays; the two notes are kept as one.
    @Test func theSixGoAndWhatPointedAtThemFollows() throws {
        let queue = try Self.importedAsBens()

        try Migrations.migrator.migrate(queue)

        try queue.read { database in
            #expect(try String.fetchAll(database, sql: "SELECT id FROM exercise") == [Self.hisOwn])
            #expect(try String.fetchAll(database, sql: "SELECT exercise_id FROM exercise_muscle") == [Self.hisOwn])
            let changes = try String.fetchAll(
                database, sql: "SELECT exercise_id FROM workout_change ORDER BY exercise_id")
            #expect(
                changes == [
                    Self.hisOwn, "db-curls", "dips", "face-pulls", "hip-adduction", "jump-lunge",
                    "lat-pulldown-machine", "leg-extension",
                ])
            #expect(
                try Row.fetchAll(database, sql: "SELECT exercise_id, rpe FROM workout_exercise ORDER BY exercise_id")
                    .map { "\($0["exercise_id"] as String) \($0["rpe"] as Int)" } == ["db-curls 7", "hip-adduction 8"])
            #expect(
                try String.fetchAll(database, sql: "SELECT text FROM workout_note WHERE exercise_id = 'hip-adduction'")
                    == ["Felt fine\nHip Adductors"])
            #expect(try String.fetchAll(database, sql: "SELECT exercise_id FROM exercise_link") == ["db-curls"])
            let slots = try String.fetchAll(database, sql: "SELECT slot_id FROM workout_order ORDER BY position")
            #expect(slots == ["hip-adduction", "db-curls", "dips"])
        }
    }

    /// The rest that can name an exercise, each where a plain move would be refused: a set running, an est. 1RM, a
    /// progression answer and a skip reason, a swap that stood in for an added one (and one that would then stand in
    /// for itself), an archive and an edit.
    @Test func everyOtherRowFollowsAndNoneRefusesTheMove() throws {
        let queue = try Self.importedAsBens()

        try Migrations.migrator.migrate(queue)

        try queue.read { database in
            let timer = try Row.fetchOne(database, sql: "SELECT exercise_id, set_number FROM workout_timer")
            #expect(timer?["exercise_id"] == "hip-adduction")
            #expect(timer?["set_number"] == 3)
            let maxes = try Row.fetchAll(database, sql: "SELECT lift_id, pounds FROM estimated_max ORDER BY lift_id")
                .map { "\($0["lift_id"] as String) \($0["pounds"] as Double)" }
            #expect(maxes == ["db-curls 40.0", "hip-adduction 200.0"])
            #expect(
                try String.fetchAll(database, sql: "SELECT exercise_id || ' ' || direction FROM workout_progression")
                    == ["hip-adduction up"])
            #expect(
                try String.fetchAll(database, sql: "SELECT exercise_id FROM workout_skip_reason") == ["db-curls"])
            #expect(
                try String.fetchAll(
                    database,
                    sql: "SELECT exercise_id || ' ' || replaces FROM workout_change WHERE replaces IS NOT NULL")
                    == ["face-pulls jump-lunge"])
            #expect(try Int.fetchOne(database, sql: "SELECT count(*) FROM exercise_archive") == 0)
            #expect(try Int.fetchOne(database, sql: "SELECT count(*) FROM exercise_edit") == 0)
            #expect(try Row.fetchAll(database, sql: "PRAGMA foreign_key_check").isEmpty)
        }
    }

    /// Run once by the migrator; run again, its statements find nothing left to merge.
    @Test func runningItTwiceChangesNothing() throws {
        let queue = try Self.importedAsBens()
        try Migrations.migrator.migrate(queue)
        let once = try queue.read(Self.everyRow)

        try queue.write { try $0.execute(sql: Migrations.oldExerciseMergeV30) }

        #expect(try queue.read(Self.everyRow) == once)
    }

    @Test func aDatabaseWithoutTheSixIsUntouched() throws {
        let queue = try DatabaseQueue()
        try Migrations.migrator.migrate(queue, upTo: "v29")
        try queue.write { database in
            try Self.insertExercise(Self.hisOwn, "Cable Curls", in: database)
            try database.execute(
                sql: """
                    INSERT INTO workout (id, started_at, started_zone, finished_at, created_at, updated_at)
                    VALUES (?1, ?2, 'America/Chicago', ?2, ?2, ?2)
                    """,
                arguments: [Self.loose, Self.made])
            try Self.insertSets(of: Self.hisOwn, in: Self.loose, from: 700, pounds: [0], database)
        }
        let before = try queue.read(Self.everyRow)

        try Migrations.migrator.migrate(queue)

        #expect(try queue.read(Self.everyRow) == before)
    }

    /// Through the store: the six are no longer added exercises, and History holds every set.
    @Test func theStoreReadsTheMergedHistory() throws {
        let folder = TemporaryFolder()
        defer { folder.remove() }
        try FileManager.default.createDirectory(
            at: folder.database.deletingLastPathComponent(), withIntermediateDirectories: true)
        let queue = try Self.importedAsBens(at: folder.database.path)
        try queue.close()

        let store = try Store(.file(folder.database))

        #expect(try store.exercises().added.map(\.id) == [Self.hisOwn])
        let sets = try store.history().workouts.flatMap(\.sets)
        #expect(sets.count == 19)
        #expect(sets.filter { $0.exerciseID == "db-curls" }.map(\.values.pounds) == [35, 35])
    }
}

// MARK: - The database as the import left it

extension OldExerciseMergeMigrationTests {
    fileprivate struct LoggedSet: Equatable {
        let id: String
        let workout: String
        let exercise: String
        let number: Int
        let pounds: Double?
    }

    private static func sets(_ database: Database) throws -> [LoggedSet] {
        try Row.fetchAll(
            database, sql: "SELECT id, workout_id, exercise_id, set_number, pounds FROM workout_set ORDER BY id"
        ).map {
            LoggedSet(
                id: $0["id"],
                workout: $0["workout_id"],
                exercise: $0["exercise_id"],
                number: $0["set_number"],
                pounds: $0["pounds"])
        }
    }

    /// Every row of every table but GRDB's and SQLite's own, each a column-to-value map, in rowid order.
    private static func everyRow(_ database: Database) throws -> [String: [[String: DatabaseValue]]] {
        let tables = try String.fetchAll(
            database,
            sql: """
                SELECT name FROM sqlite_master
                WHERE type = 'table' AND name NOT LIKE 'sqlite_%' AND name NOT LIKE 'grdb_%'
                """)
        var rows: [String: [[String: DatabaseValue]]] = [:]
        for table in tables {
            rows[table] = try Row.fetchAll(database, sql: "SELECT * FROM \(table) ORDER BY rowid").map { row in
                Dictionary(uniqueKeysWithValues: row.columnNames.map { ($0, row[$0] as DatabaseValue) })
            }
        }
        return rows
    }

    /// The schema before `v30`, holding what the import wrote from a file like Ben's: a workout without a program
    /// (March, Functional Athlete v2) with Curls, Dips / Tricep Work and Custom Exercise, and the hip adduction
    /// beside it, all adds; a run's workout with Leg Extension, Jump Lunges and Lat Pulldowns - Machine added, and
    /// an exercise Ben added himself.
    private static func importedAsBens(at path: String? = nil) throws -> DatabaseQueue {
        let queue = try path.map { try DatabaseQueue(path: $0) } ?? DatabaseQueue()
        try Migrations.migrator.migrate(queue, upTo: "v29")
        try queue.write { database in
            for (id, name) in [
                (curls, "Curls"), (tricepWork, "Dips / Tricep Work"), (custom, "Custom Exercise"),
                (legExtension, "Leg Extension"), (jumpLunges, "Jump Lunges"), (latMachine, "Lat Pulldowns - Machine"),
                (hisOwn, "Cable Curls"),
            ] {
                try insertExercise(id, name, in: database)
            }
            try fillLoose(database)
            try fillProgram(database)
            try fillTheRest(database)
        }
        return queue
    }

    private static func insertExercise(_ id: String, _ name: String, in database: Database) throws {
        try database.execute(
            sql: """
                INSERT INTO exercise (id, name, counted_by, weight, lift_type, progression_step, created_at, updated_at)
                VALUES (?1, ?2, 'reps', 'whole', 'accessory', 5, ?3, ?3)
                """,
            arguments: [id, name, made])
        try database.execute(
            sql: "INSERT INTO exercise_muscle (exercise_id, muscle) VALUES (?, 'biceps')", arguments: [id])
    }

    private static func fillLoose(_ database: Database) throws {
        try database.execute(
            sql: """
                INSERT INTO workout (id, started_at, started_zone, finished_at, created_at, updated_at)
                VALUES (?1, '2026-03-09T14:00:00.000Z', 'America/Chicago', '2026-03-09T15:00:00.000Z', ?2, ?2)
                """,
            arguments: [loose, made])
        try insertSets(of: "hip-adduction", in: loose, from: 300, pounds: [90], database)
        try insertSets(of: custom, in: loose, from: 301, pounds: [110, 110, 110], database)
        try insertSets(of: curls, in: loose, from: 400, pounds: [0, 0], database)
        try insertSets(of: tricepWork, in: loose, from: 500, pounds: [nil, nil, nil], database)
        for (index, exercise) in ["hip-adduction", custom, curls, tricepWork].enumerated() {
            try insertAdd(of: exercise, in: loose, number: 10 + index, database)
        }
        for (position, slot) in ["hip-adduction", custom, curls, tricepWork].enumerated() {
            try database.execute(
                sql: """
                    INSERT INTO workout_order (id, workout_id, slot_id, position, created_at, updated_at)
                    VALUES (?, ?, ?, ?, ?5, ?5)
                    """,
                arguments: [uuid(20 + position), loose, slot, position, made])
        }
        let arguments: StatementArguments = [
            "workout": loose, "custom": custom, "curls": curls, "made": made, "rpe1": uuid(30), "rpe2": uuid(31),
            "rpe3": uuid(32), "note1": uuid(33), "note2": uuid(34), "link": uuid(35),
        ]
        for sql in [
            """
            INSERT INTO workout_exercise (id, workout_id, exercise_id, rpe, created_at, updated_at)
            VALUES (:rpe1, :workout, 'hip-adduction', 8, :made, :made), (:rpe2, :workout, :custom, 9, :made, :made),
                (:rpe3, :workout, :curls, 7, :made, :made)
            """,
            """
            INSERT INTO workout_note (id, workout_id, exercise_id, text, created_at, updated_at)
            VALUES (:note1, :workout, 'hip-adduction', 'Felt fine', :made, :made),
                (:note2, :workout, :custom, 'Hip Adductors', :made, :made)
            """,
            """
            INSERT INTO exercise_link (id, exercise_id, address, title, created_at, updated_at)
            VALUES (:link, :curls, 'https://example.com', 'Curls', :made, :made)
            """,
        ] {
            try database.execute(sql: sql, arguments: arguments)
        }
    }

    private static func fillProgram(_ database: Database) throws {
        try database.execute(
            sql: """
                INSERT INTO program_run (id, program_id, started_on, ended_on, created_at, updated_at)
                VALUES (?, 'functional-athlete', '2026-03-16', '2026-06-14', ?2, ?2)
                """,
            arguments: [run, made])
        try database.execute(
            sql: """
                INSERT INTO workout (id, run_id, week, session_id, started_at, started_zone, finished_at, created_at,
                    updated_at)
                VALUES (?, ?, 5, 'lower-strength', '2026-04-14T14:00:00.000Z', 'America/Chicago',
                    '2026-04-14T15:00:00.000Z', ?3, ?3)
                """,
            arguments: [program, run, made])
        try insertSets(of: legExtension, in: program, from: 600, pounds: [160, 160, 160], database)
        try insertSets(of: jumpLunges, in: program, from: 610, pounds: [nil, nil, nil], database)
        try insertSets(of: latMachine, in: program, from: 620, pounds: [125, 125, 125], database)
        try insertSets(of: hisOwn, in: program, from: 630, pounds: [0], database)
        for (index, exercise) in [legExtension, jumpLunges, latMachine, hisOwn].enumerated() {
            try insertAdd(of: exercise, in: program, number: 40 + index, database)
        }
    }

    /// A set running on Custom Exercise's second; est. 1RMs and answers on it and on Hip Adduction; Curls' est. 1RM and
    /// skip; swaps of Face Pull for Jump Lunges and Bicep Curl for Curls; an archive and an edit.
    private static func fillTheRest(_ database: Database) throws {
        let arguments: StatementArguments = [
            "loose": loose, "program": program, "custom": custom, "curls": curls, "tricepWork": tricepWork,
            "jumpLunges": jumpLunges, "made": made, "timer": uuid(50), "max1": uuid(51), "max2": uuid(52),
            "max3": uuid(53), "up": uuid(54), "down": uuid(55), "skip": uuid(56), "swap1": uuid(57), "swap2": uuid(58),
        ]
        // One statement a call, sharing the named arguments.
        for sql in [
            """
            INSERT INTO workout_timer (id, workout_id, exercise_id, set_number, started_at, started_zone, created_at,
                updated_at)
            VALUES (:timer, :loose, :custom, 2, :made, 'America/Chicago', :made, :made)
            """,
            """
            INSERT INTO estimated_max (id, lift_id, pounds, created_at, updated_at)
            VALUES (:max1, 'hip-adduction', 200, :made, :made), (:max2, :custom, 150, :made, :made),
                (:max3, :curls, 40, :made, :made)
            """,
            """
            INSERT INTO workout_progression (id, workout_id, exercise_id, direction, pounds, taken, created_at,
                updated_at)
            VALUES (:up, :loose, 'hip-adduction', 'up', 95, 1, :made, :made),
                (:down, :loose, :custom, 'down', 105, 0, :made, :made)
            """,
            """
            INSERT INTO workout_skip_reason (id, workout_id, exercise_id, reason, created_at, updated_at)
            VALUES (:skip, :loose, :curls, 'no-equipment', :made, :made)
            """,
            """
            INSERT INTO workout_change (id, workout_id, exercise_id, replaces, created_at, updated_at)
            VALUES (:swap1, :program, 'face-pulls', :jumpLunges, :made, :made),
                (:swap2, :program, 'db-curls', :curls, :made, :made)
            """,
            """
            INSERT INTO exercise_archive (exercise_id, archived_on, created_at, updated_at)
            VALUES (:tricepWork, '2026-12-21', :made, :made)
            """,
            """
            INSERT INTO exercise_edit (exercise_id, name, lift_type, progression_step, created_at, updated_at)
            VALUES (:custom, 'Custom Exercise', 'accessory', 5, :made, :made)
            """,
        ] {
            try database.execute(sql: sql, arguments: arguments)
        }
    }

    /// Logged sets numbered from 1, their ids counting up from `first`.
    private static func insertSets(
        of exercise: String, in workout: String, from first: Int, pounds: [Double?], _ database: Database
    ) throws {
        for (index, weight) in pounds.enumerated() {
            try database.execute(
                sql: """
                    INSERT INTO workout_set (id, workout_id, exercise_id, set_number, pounds, reps, logged_at,
                        logged_zone, created_at, updated_at)
                    VALUES (?, ?, ?, ?, ?, 10, '2026-03-09T14:30:00.000Z', 'America/Chicago', ?6, ?6)
                    """,
                arguments: [uuid(first + index), workout, exercise, index + 1, weight, made])
        }
    }

    /// An add as the import writes it (`Store.insertAdd`): planned as it was done.
    private static func insertAdd(of exercise: String, in workout: String, number: Int, _ database: Database) throws {
        try database.execute(
            sql: """
                INSERT INTO workout_change (id, workout_id, exercise_id, planned_sets, planned_kind, planned_amount,
                    created_at, updated_at)
                VALUES (?, ?, ?, 3, 'reps', 10, ?4, ?4)
                """,
            arguments: [uuid(number), workout, exercise, made])
    }

    private static func uuid(_ number: Int) -> String {
        "00000000-0000-4000-8000-" + String(format: "%012d", number)
    }
}
