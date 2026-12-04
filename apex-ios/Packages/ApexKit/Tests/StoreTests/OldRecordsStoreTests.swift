import Core
import Foundation
import GRDB
import Testing
import Training

@testable import Store

/// Bringing the old records over (segment 11): the store reads an old-format file, built here by the old schema's
/// own SQL, on a read-only connection, and writes what fits in one transaction, into an empty database only.
struct OldRecordsStoreTests {
    private static let zone = TimeZone(identifier: "America/Chicago") ?? .gmt

    /// An old app's database file, made by its schema, holding one run of Pillars with one session done.
    private static func oldFile(in folder: TemporaryFolder, version: Int = OldAppSchema.version, wal: Bool = false)
        throws -> URL
    {
        let url = folder.url.appending(path: "old/apex.db")
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        let queue = try DatabaseQueue(path: url.path)
        try queue.writeWithoutTransaction { database in
            if wal { try database.execute(sql: "PRAGMA journal_mode = WAL") }
            try database.execute(sql: OldAppSchema.sql)
            try database.execute(
                sql: """
                    INSERT INTO schema_info (key, value) VALUES ('schema_version', ?);
                    INSERT INTO programs (id, name, duration_weeks, created_date, status, definition_json,
                        one_rm_values, activated_date, bundled_id)
                    VALUES ('p1', 'Functional Athlete — Pillars', 11, '2026-07-01', 'active', '{}',
                        '{"back_squat": 315}', '2026-08-02', 'functional-athlete-pillars');
                    INSERT INTO sessions (id, program_id, week_number, block_name, day_template_id, scheduled_day,
                        actual_day, date, notes, started_at, completed_at)
                    VALUES ('s1', 'p1', 2, 'Hypertrophy', 'sunday', 'sunday', 'sunday', '2026-08-09', 'Good',
                        '2026-08-09T22:30:00.000Z', '2026-08-09T23:40:00.000Z');
                    INSERT INTO exercises (id, name, type) VALUES ('back_squat', 'Back Squat', 'main');
                    INSERT INTO set_logs (id, session_id, exercise_id, set_number, actual_weight, actual_reps, rpe,
                        status, timestamp)
                    VALUES ('a', 's1', 'back_squat', 1, 225, 5, 8, 'completed', '2026-08-09T22:40:00.000Z'),
                        ('b', 's1', 'back_squat', 2, 225, 5, 8, 'completed', '2026-08-09T22:45:00.000Z'),
                        ('c', 's1', 'back_squat', 3, NULL, NULL, NULL, 'skipped', NULL);
                    INSERT INTO session_protocols (session_id, type, protocol_name, completed)
                    VALUES ('s1', 'warmup', 'Jump Rope', 1);
                    INSERT INTO exercise_notes (id, session_id, exercise_id, note, created_at)
                    VALUES ('n', 's1', 'back_squat', 'Belt', '2026-08-09');
                    INSERT INTO weight_adjustments (id, exercise_id, program_id, session_id, old_weight, new_weight,
                        reason)
                    VALUES ('w', 'back_squat', 'p1', 's1', 225, 230, 'easy');
                    INSERT INTO run_logs (id, session_id, date, duration_min, distance, pain_level, pain_level_24h,
                        notes, included_pickups)
                    VALUES ('r', 's1', '2026-08-11', 30, 3, 2, 3, 'Easy', 1),
                        ('r2', NULL, '2026-08-12', 20, NULL, 0, NULL, NULL, 0);
                    INSERT INTO exercise_resources (id, exercise_id, label, url, created_at)
                    VALUES ('l', 'back_squat', 'Cues', 'https://example.com/squat', '2026-08-01 10:00:00');
                    """, arguments: [String(version)])
        }
        try queue.close()
        return url
    }

    private static func count(_ table: String, in store: Store) throws -> Int {
        try store.queue.read { try Int.fetchOne($0, sql: "SELECT COUNT(*) FROM \(table)") ?? 0 }
    }

    @Test func theOldRecordsComeOverIntoAnEmptyDatabaseAndTheAppReadsThem() throws {
        let folder = TemporaryFolder()
        defer { folder.remove() }
        let file = try Self.oldFile(in: folder)
        let before = try Data(contentsOf: file)
        let store = try Store(.inMemory)

        let report = try store.bringOver(from: file, zone: Self.zone)

        #expect(
            report.written
                == CarryOver.Counts(
                    runs: 1,
                    workouts: 1,
                    sets: 2,
                    ratings: 1,
                    protocols: 1,
                    notes: 2,
                    answers: 1,
                    estimatedMaxes: 1,
                    loggedRuns: 1,
                    links: 1))
        #expect(
            report.leftOut == [
                .notDone: 1, .noDistance: 1, .fieldNoHome("run_logs.session_id"): 1, .libraryNotNeeded: 1,
            ])
        #expect(report.read["set_logs"] == 3)
        let history = try store.history().runs
        #expect(history.map(\.run.programID) == ["pillars"])
        let workout = try #require(history.first?.workouts.first)
        #expect(workout.zone == Self.zone)
        #expect(workout.sets.map(\.values.pounds) == [225, 225])
        #expect(workout.ratings == ["back-squat": 8])
        #expect(try Self.count("workout_note", in: store) == 2)
        #expect(try store.estimatedMaxes() == ["back-squat": 315])
        #expect(try Self.count("workout_protocol", in: store) == 1)
        #expect(try Self.count("workout_progression", in: store) == 1)
        let run = try #require(try store.loggedRuns().first)
        #expect(run.day == Day(iso: "2026-08-11"))
        #expect(abs(run.meters - 3 * 1_609.344) < 0.000_1)
        #expect(run.seconds == 1_800)
        #expect([run.painDuring, run.painAfter] == [2, 3])
        #expect(run.note == "Easy")
        #expect(run.hasIntervals)
        #expect(try store.links(of: "back-squat").map(\.title) == ["Cues"])
        #expect(try Data(contentsOf: file) == before)
    }

    @Test func aFileTheOldAppLeftInWALModeIsReadToo() throws {
        let folder = TemporaryFolder()
        defer { folder.remove() }
        let store = try Store(.inMemory)

        let report = try store.bringOver(from: try Self.oldFile(in: folder, wal: true), zone: Self.zone)

        #expect(report.written.workouts == 1)
    }

    @Test func aDatabaseHoldingAnyRowIsRefusedAndNothingIsWritten() throws {
        let folder = TemporaryFolder()
        defer { folder.remove() }
        let store = try Store(.inMemory)
        try store.setEstimatedMax(300, for: "back-squat")

        #expect(throws: StoreError.notEmpty) {
            try store.bringOver(from: try Self.oldFile(in: folder), zone: Self.zone)
        }
        #expect(try Self.count("program_run", in: store) == 0)
        #expect(try store.estimatedMaxes() == ["back-squat": 300])
    }

    /// A write that fails midway, at its last insert (the est. 1RMs), takes back everything written before it in
    /// the same transaction: the database holds no record, and the import tried again brings everything over.
    @Test func aWriteFailingMidwayLeavesTheDatabaseHoldingNoRecord() throws {
        let folder = TemporaryFolder()
        defer { folder.remove() }
        let file = try Self.oldFile(in: folder)
        let store = try Store(.inMemory)
        try store.queue.write { database in
            try database.execute(
                sql: """
                    CREATE TRIGGER refuse_max BEFORE INSERT ON estimated_max
                    BEGIN SELECT RAISE(ABORT, 'refused at the last insert'); END
                    """)
        }

        #expect(throws: DatabaseError.self) {
            try store.bringOver(from: file, zone: Self.zone)
        }
        #expect(try !store.holdsRecords())
        #expect(try Self.count("program_run", in: store) == 0)
        #expect(try Self.count("workout", in: store) == 0)
        #expect(try Self.count("exercise", in: store) == 0)

        try store.queue.write { try $0.execute(sql: "DROP TRIGGER refuse_max") }
        let report = try store.bringOver(from: file, zone: Self.zone)

        #expect(report.written.workouts == 1)
        #expect(try Self.count("workout", in: store) == 1)
        #expect(try store.holdsRecords())
    }

    /// What decides both Settings' row and the import's refusal: any row of any table but `setting`.
    @Test func aDatabaseHoldsNoRecordWhenNewOrHoldingOnlyASetting() throws {
        let store = try Store(.inMemory)
        #expect(try !store.holdsRecords())

        try store.setWeightUnit(.kilograms)

        #expect(try !store.holdsRecords())
    }

    @Test func aProgramStartedIsARecord() throws {
        let store = try Store(.inMemory)

        try store.startRun(of: "pillars", on: try #require(Day(iso: "2026-08-02")))

        #expect(try store.holdsRecords())
    }

    @Test func anEstimatedMaxIsARecord() throws {
        let store = try Store(.inMemory)

        try store.setEstimatedMax(300, for: "back-squat")

        #expect(try store.holdsRecords())
    }

    @Test func theOldRecordsBroughtOverAreRecords() throws {
        let folder = TemporaryFolder()
        defer { folder.remove() }
        let store = try Store(.inMemory)

        _ = try store.bringOver(from: try Self.oldFile(in: folder), zone: Self.zone)

        #expect(try store.holdsRecords())
    }

    /// A units setting is not a record: a database holding one still takes the old records, and keeps the setting.
    @Test func aDatabaseHoldingOnlyASettingTakesTheOldRecords() throws {
        let folder = TemporaryFolder()
        defer { folder.remove() }
        let store = try Store(.inMemory)
        try store.setWeightUnit(.kilograms)

        let report = try store.bringOver(from: try Self.oldFile(in: folder), zone: Self.zone)

        #expect(report.written.workouts == 1)
        #expect(try store.units().weight == .kilograms)
    }

    @Test func aFileOfAnotherVersionIsRefused() throws {
        let folder = TemporaryFolder()
        defer { folder.remove() }
        let store = try Store(.inMemory)

        #expect(throws: StoreError.notTheOldApp("16")) {
            try store.bringOver(from: try Self.oldFile(in: folder, version: 16), zone: Self.zone)
        }
    }

    @Test func aFileThatIsNotTheOldAppsIsRefused() throws {
        let folder = TemporaryFolder()
        defer { folder.remove() }
        let store = try Store(.inMemory)
        _ = try Store(.file(folder.database))

        #expect(throws: StoreError.notTheOldApp("none")) { try store.bringOver(from: folder.database, zone: Self.zone) }
        #expect(throws: (any Error).self) {
            try store.bringOver(from: folder.url.appending(path: "missing.db"), zone: Self.zone)
        }
    }

    /// As Export Backup and the iCloud copy leave it: one file in WAL mode, with nothing beside it, in a folder
    /// (as one picked in Files) that nothing may be written to.
    @Test func aWALFileAloneInAFolderNothingCanBeWrittenToIsReadAndLeftAsItWas() throws {
        let folder = TemporaryFolder()
        let file = try Self.oldFile(in: folder, wal: true)
        let old = file.deletingLastPathComponent()
        for suffix in ["-wal", "-shm"] where FileManager.default.fileExists(atPath: file.path + suffix) {
            try FileManager.default.removeItem(atPath: file.path + suffix)
        }
        try FileManager.default.setAttributes([.posixPermissions: 0o555], ofItemAtPath: old.path)
        defer {
            // try?: the folder is the test's own; putting its permission back only lets it be removed.
            try? FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: old.path)
            folder.remove()
        }
        let before = try FileManager.default.contentsOfDirectory(atPath: old.path)
        let store = try Store(.inMemory)

        let report = try store.bringOver(from: file, zone: Self.zone)

        #expect(report.written.workouts == 1)
        #expect(try FileManager.default.contentsOfDirectory(atPath: old.path) == before)
    }

    @Test func aCountOfRepsWrittenAsAFractionComesOverWhole() throws {
        let folder = TemporaryFolder()
        defer { folder.remove() }
        let file = try Self.oldFile(in: folder)
        let queue = try DatabaseQueue(path: file.path)
        try queue.write { try $0.execute(sql: "UPDATE set_logs SET actual_reps = 5.4 WHERE id = 'a'") }
        try queue.close()
        let store = try Store(.inMemory)

        _ = try store.bringOver(from: file, zone: Self.zone)

        let workout = try #require(try store.history().runs.first?.workouts.first)
        #expect(workout.sets.map(\.values.reps) == [5, 5])
    }

    /// Issue 234: an exercise this build lacks comes over as an added one, written before the sets that name it, and
    /// a workout left running for days comes over two hours long.
    @Test func anOldExerciseComesOverAddedAndALongWorkoutCapped() throws {
        let folder = TemporaryFolder()
        defer { folder.remove() }
        let file = try Self.oldFile(in: folder)
        let queue = try DatabaseQueue(path: file.path)
        try queue.write {
            try $0.execute(
                sql: """
                    INSERT INTO exercises (id, name, type, muscle_groups, weight_increment)
                    VALUES ('leg_extension', 'Leg Extension', 'accessory', '["quads"]', 5);
                    INSERT INTO set_logs (id, session_id, exercise_id, set_number, actual_weight, actual_reps, status,
                        timestamp)
                    VALUES ('d', 's1', 'leg_extension', 1, 90, 12, 'completed', '2026-08-09T23:00:00.000Z');
                    UPDATE sessions SET completed_at = '2026-08-12T22:30:00.000Z' WHERE id = 's1';
                    """)
        }
        try queue.close()
        let store = try Store(.inMemory)

        let report = try store.bringOver(from: file, zone: Self.zone)

        let added = try #require(try store.exercises().added.first)
        #expect(added.name == "Leg Extension")
        #expect(added.muscles == [.quads])
        let workout = try #require(try store.history().runs.first?.workouts.first)
        #expect(workout.sets.map(\.exerciseID).contains(added.id))
        #expect(workout.finishedAt == workout.startedAt.addingTimeInterval(CarryOver.longestWorkout))
        #expect(report.written.exercises == 1)
        #expect(report.capped == 1)
    }
}
