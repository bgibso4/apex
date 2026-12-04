import Foundation
import GRDB
import Testing

@testable import Store

/// The `workout` table as migration `v25` rebuilds it: a workout of one session of one week of one run, or of none
/// (a workout without a program). Rows go in as SQL, past the store's own statements, as a restore or a later
/// writer could.
struct WithoutProgramTableTests {
    private static let run = "0b5f8a52-3c1d-4e6f-9a7b-1c2d3e4f5a6b"
    private static let moment = "2026-08-20T14:03:27.123Z"
    private static let later = "2026-08-20T15:03:27.123Z"

    /// A workout's place: nil for each of the three is the column's NULL.
    private struct Place {
        var run: String? = WithoutProgramTableTests.run
        var week: Int? = 1
        var session: String? = "upper-strength"

        static let none = Self(run: nil, week: nil, session: nil)
    }

    @Test func aWorkoutIsOfASessionOrOfNone() throws {
        let queue = try migrated()

        try insertWorkout(1, at: Place(), finished: true, into: queue)
        try insertWorkout(2, at: .none, into: queue)
    }

    @Test(arguments: [
        ("0b5f8a52-3c1d-4e6f-9a7b-1c2d3e4f5a6b" as String?, 1 as Int?, nil as String?),
        ("0b5f8a52-3c1d-4e6f-9a7b-1c2d3e4f5a6b", nil, "upper-strength"),
        (nil, 1, "upper-strength"),
        (nil, nil, "upper-strength"),
        (nil, 1, nil),
        ("0b5f8a52-3c1d-4e6f-9a7b-1c2d3e4f5a6b", nil, nil),
    ])
    func aPlaceIsAllThreeOrNone(run: String?, week: Int?, session: String?) throws {
        let queue = try migrated()

        #expect(throws: DatabaseError.self) {
            try insertWorkout(1, at: Place(run: run, week: week, session: session), into: queue)
        }
    }

    /// The unique index counts NULLs as distinct: any number of workouts without a program, finished.
    @Test func workoutsWithoutAProgramAreNotOneSession() throws {
        let queue = try migrated()

        try insertWorkout(1, at: .none, finished: true, into: queue)
        try insertWorkout(2, at: .none, finished: true, into: queue)
        try insertWorkout(3, at: .none, into: queue)
    }

    @Test func aRunsSessionIsStillDoneOnce() throws {
        let queue = try migrated()
        try insertWorkout(1, at: Place(), finished: true, into: queue)

        #expect(throws: DatabaseError.self) { try insertWorkout(2, at: Place(), finished: true, into: queue) }
    }

    @Test func oneWorkoutIsOpenAtATimeWithOrWithoutAProgram() throws {
        let queue = try migrated()
        try insertWorkout(1, at: Place(), into: queue)

        #expect(throws: DatabaseError.self) { try insertWorkout(2, at: .none, into: queue) }
    }

    /// `v25` keeps every workout with its run, week and session, and the rows that name it keep naming it.
    @Test func v25KeepsTheWorkoutsBeforeIt() throws {
        let queue = try DatabaseQueue()
        try Migrations.migrator.migrate(queue, upTo: "v24")
        try insertWorkout(1, at: Place(), finished: true, into: queue)
        try insertWorkout(2, at: Place(week: 2), into: queue)
        try queue.write { database in
            try database.execute(
                sql: """
                    INSERT INTO workout_change (id, workout_id, exercise_id, replaces, created_at, updated_at)
                    VALUES (?, ?, 'dumbbell-row', 'barbell-row', ?, ?)
                    """,
                arguments: [Self.id(9), Self.id(1), Self.moment, Self.moment]
            )
        }

        try Migrations.migrator.migrate(queue, upTo: "v25")

        let rows = try queue.read { try Row.fetchAll($0, sql: "SELECT * FROM workout ORDER BY id") }
        #expect(rows.map { $0["run_id"] as String? } == [Self.run, Self.run])
        #expect(rows.map { $0["week"] as Int? } == [1, 2])
        #expect(rows.map { $0["session_id"] as String? } == ["upper-strength", "upper-strength"])
        #expect(rows.map { $0["finished_at"] as String? } == [Self.later, nil])
        let changed = try queue.read {
            try String.fetchAll(
                $0, sql: "SELECT workout_id FROM workout_change JOIN workout ON workout.id = workout_id")
        }
        #expect(changed == [Self.id(1)])
        let broken = try queue.read { try Row.fetchAll($0, sql: "PRAGMA foreign_key_check") }
        #expect(broken.isEmpty)
    }

    private static func id(_ number: Int) -> String {
        "00000000-0000-4000-8000-00000000000\(number)"
    }

    private func migrated() throws -> DatabaseQueue {
        let queue = try DatabaseQueue()
        try Migrations.migrator.migrate(queue, upTo: "v25")
        return queue
    }

    private func insertWorkout(_ number: Int, at place: Place, finished: Bool = false, into queue: DatabaseQueue)
        throws
    {
        try queue.write { database in
            try database.execute(
                sql: """
                    INSERT OR IGNORE INTO program_run (id, program_id, started_on, created_at, updated_at)
                    VALUES (?, 'pillars', '2026-08-16', ?, ?)
                    """,
                arguments: [Self.run, Self.moment, Self.moment]
            )
            try database.execute(
                sql: """
                    INSERT INTO workout (id, run_id, week, session_id, started_at, started_zone, finished_at,
                        created_at, updated_at)
                    VALUES (?, ?, ?, ?, ?, 'Pacific/Honolulu', ?, ?, ?)
                    """,
                arguments: [
                    Self.id(number), place.run, place.week, place.session, Self.moment,
                    finished ? Self.later : nil, Self.moment, Self.moment,
                ]
            )
        }
    }
}
