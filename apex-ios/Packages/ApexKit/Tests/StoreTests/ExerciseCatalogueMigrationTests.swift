import Foundation
import GRDB
import Testing
import Training

@testable import Store

/// Migration `v29` on a database as Ben's is today (build plan step 2, the catalogue page, 2026-12-22): built-ins
/// he edited, exercises he added, an archive and a link, and a workout with sets of every kind. Every row of every
/// table reads back the same; an added exercise gains what it behaved as (reps; None if Bodyweight, else Whole
/// load), and an edit of a built-in gains empty columns, so it keeps the built-in's own.
struct ExerciseCatalogueMigrationTests {
    private static let made = "2026-12-10T14:03:27.123Z"
    private static let run = "00000000-0000-4000-8000-000000000001"
    private static let workout = "00000000-0000-4000-8000-000000000002"
    private static let sledPush = "00000000-0000-4000-8000-0000000000a1"
    private static let nordicCurl = "00000000-0000-4000-8000-0000000000a2"
    private static let pecDeck = "00000000-0000-4000-8000-0000000000a3"

    /// The new columns, by table: the rest of each row is what it was.
    private static let added: [String: [String]] = [
        "exercise": ["counted_by", "weight"], "exercise_edit": ["counted_by", "weight"],
    ]

    @Test func everyRowReadsBackTheSameAndGainsWhatItBehavedAs() throws {
        let folder = TemporaryFolder()
        defer { folder.remove() }
        try FileManager.default.createDirectory(
            at: folder.database.deletingLastPathComponent(), withIntermediateDirectories: true)
        let queue = try DatabaseQueue(path: folder.database.path)
        try Migrations.migrator.migrate(queue, upTo: "v28")
        try queue.write(Self.fillAsToday)
        let before = try queue.read(Self.everyRow)

        try Migrations.migrator.migrate(queue)

        let after = try queue.read(Self.everyRow)
        #expect(Set(after.keys) == Set(before.keys))
        for (table, rows) in before {
            let kept = after[table]?.map { $0.filter { Self.added[table]?.contains($0.key) != true } }
            #expect(kept == rows, "\(table)")
        }
        #expect(try queue.read { try Row.fetchAll($0, sql: "PRAGMA foreign_key_check") }.isEmpty)
        let gained = try queue.read { database in
            try Row.fetchAll(database, sql: "SELECT id, counted_by, weight FROM exercise ORDER BY id").map {
                [$0["id"] as String, $0["counted_by"] as String, $0["weight"] as String]
            }
        }
        #expect(
            gained == [
                [Self.sledPush, "reps", "whole"], [Self.nordicCurl, "reps", "none"], [Self.pecDeck, "reps", "whole"],
            ])
        let edits = try queue.read { database in
            try Row.fetchAll(database, sql: "SELECT counted_by, weight FROM exercise_edit").map {
                [$0["counted_by"] as String?, $0["weight"] as String?]
            }
        }
        #expect(edits == [[nil, nil], [nil, nil]])
        try queue.close()

        try readsAsBefore(Store(.file(folder.database)))
    }

    /// Through the store: the added exercises behave as they did, the edited built-ins keep the library's counting
    /// and weight (Dips stays Added to body, Copenhagen Plank stays timed), and the workout's sets are all there.
    private func readsAsBefore(_ store: Store) throws {
        let stored = try store.exercises()
        let added = Dictionary(uniqueKeysWithValues: stored.added.map { ($0.id, $0) })
        #expect(added[Self.sledPush]?.countedBy == .reps)
        #expect(added[Self.sledPush]?.weight == .whole)
        #expect(added[Self.sledPush]?.muscles == [.quads, .glutes])
        #expect(added[Self.sledPush]?.progressionStep == 10)
        #expect(added[Self.nordicCurl]?.weight == Exercise.Weight.none)
        #expect(added[Self.nordicCurl]?.note == "Slow down")
        #expect(added[Self.pecDeck]?.equipment == nil)
        #expect(stored.archived.keys.sorted() == [Self.pecDeck, "back-squat"])
        let catalog = ExerciseCatalog(programs: Program.builtIn, stored: stored)
        #expect(catalog.exercise("dips")?.name == "Weighted Dips")
        #expect(catalog.exercise("dips")?.weight == .added)
        #expect(catalog.exercise("dips")?.muscles == [.chest, .triceps])
        #expect(catalog.exercise("copenhagen-plank")?.countedBy == .time(clock: .hold))
        #expect(catalog.exercise("copenhagen-plank")?.progressionStep == 15)
        #expect(try store.history().workouts.flatMap(\.sets).count == 5)
        #expect(try store.lastTimes(of: [Self.sledPush])[Self.sledPush]?.sets[1]?.meters == 40)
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

    /// What Ben's database holds today, as the store and the old records' import wrote it.
    private static func fillAsToday(_ database: Database) throws {
        try fillExercises(database)
        try fillWorkout(database)
    }

    /// Exercises he added (with equipment, Bodyweight and none), built-ins he edited, an archive of each kind, a link.
    private static func fillExercises(_ database: Database) throws {
        let exercise = """
            INSERT INTO exercise (id, name, equipment, lift_type, progression_step, note, created_at, updated_at)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?)
            """
        try database.execute(
            sql: exercise, arguments: [sledPush, "Sled Push", "other", "accessory", 10, nil, made, made])
        try database.execute(
            sql: exercise,
            arguments: [nordicCurl, "Nordic Curl", "bodyweight", "automatic", 2.5, "Slow down", made, made])
        try database.execute(sql: exercise, arguments: [pecDeck, "Pec Deck", nil, "main-lift", 5, nil, made, made])
        let edit = """
            INSERT INTO exercise_edit (exercise_id, name, equipment, lift_type, progression_step, note, created_at,
                updated_at)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?)
            """
        try database.execute(
            sql: edit, arguments: ["dips", "Weighted Dips", "other", "accessory", 5, "Belt", made, made])
        try database.execute(
            sql: edit,
            arguments: ["copenhagen-plank", "Copenhagen Plank", "bodyweight", "automatic", 15, nil, made, made])
        try database.execute(
            sql:
                "INSERT INTO exercise_muscle (exercise_id, muscle) VALUES (?1, 'quads'), (?1, 'glutes'), (?2, 'hamstrings')",
            arguments: [sledPush, nordicCurl])
        try database.execute(
            sql: "INSERT INTO exercise_edit_muscle (exercise_id, muscle) VALUES ('dips', 'chest'), ('dips', 'triceps')")
        try database.execute(
            sql: """
                INSERT INTO exercise_archive (exercise_id, archived_on, created_at, updated_at)
                VALUES ('back-squat', '2026-12-11', ?1, ?1), (?2, '2026-12-11', ?1, ?1)
                """,
            arguments: [made, pecDeck])
        try database.execute(
            sql: """
                INSERT INTO exercise_link (id, exercise_id, address, title, created_at, updated_at)
                VALUES ('00000000-0000-4000-8000-000000000003', 'dips', 'https://example.com', 'Dips', ?1, ?1)
                """,
            arguments: [made])
    }

    /// A finished workout with an added exercise in it, a set of every kind (reps and pounds, typed in kilograms, a
    /// hold, a carry's meters, one not logged), an RPE, and an est. 1RM.
    private static func fillWorkout(_ database: Database) throws {
        let arguments: StatementArguments = [
            "run": run, "workout": workout, "made": made, "sledPush": sledPush, "zone": "America/Chicago",
        ]
        // One statement a call, sharing the named arguments.
        for sql in [
            """
            INSERT INTO program_run (id, program_id, started_on, created_at, updated_at)
            VALUES (:run, 'pillars', '2026-12-07', :made, :made)
            """,
            """
            INSERT INTO workout (id, run_id, week, session_id, started_at, started_zone, finished_at, created_at,
                updated_at)
            VALUES (:workout, :run, 1, 'upper-strength-heavy-pull', :made, 'America/Chicago', '2026-12-10T15:03:27.123Z', :made,
                :made)
            """,
            """
            INSERT INTO workout_change (id, workout_id, exercise_id, planned_sets, planned_kind, planned_amount,
                created_at, updated_at)
            VALUES ('00000000-0000-4000-8000-000000000004', :workout, :sledPush, 1, 'meters', 40, :made, :made)
            """,
            """
            INSERT INTO workout_set (id, workout_id, exercise_id, set_number, pounds, kilograms, reps, seconds,
                meters, logged_at, logged_zone, created_at, updated_at)
            VALUES
                ('00000000-0000-4000-8000-000000000100', :workout, 'barbell-row', 1, 135, NULL, 8, NULL, NULL, :made, :zone, :made,
                    :made),
                ('00000000-0000-4000-8000-000000000101', :workout, 'barbell-row', 2, 132.28, 60, 8, NULL, NULL, :made, :zone,
                    :made, :made),
                ('00000000-0000-4000-8000-000000000102', :workout, 'copenhagen-plank', 1, NULL, NULL, NULL, 30, NULL, :made,
                    :zone, :made, :made),
                ('00000000-0000-4000-8000-000000000103', :workout, :sledPush, 1, 90, NULL, NULL, NULL, 40, :made, :zone, :made, :made),
                ('00000000-0000-4000-8000-000000000104', :workout, 'barbell-row', 3, 135, NULL, 8, NULL, NULL, NULL, NULL,
                    :made, :made)
            """,
            """
            INSERT INTO workout_exercise (id, workout_id, exercise_id, rpe, created_at, updated_at)
            VALUES ('00000000-0000-4000-8000-000000000005', :workout, 'barbell-row', 8, :made, :made)
            """,
            """
            INSERT INTO estimated_max (id, lift_id, pounds, created_at, updated_at)
            VALUES ('00000000-0000-4000-8000-000000000006', 'back-squat', 315, :made, :made)
            """,
        ] {
            try database.execute(sql: sql, arguments: arguments)
        }
    }
}
