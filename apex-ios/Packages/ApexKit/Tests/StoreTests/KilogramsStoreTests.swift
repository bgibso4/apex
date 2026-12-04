import Core
import Foundation
import GRDB
import Testing
import Training

@testable import Store

/// A weight typed in kilograms, kept as typed beside its pounds (migration `v22`; issue 262, 4).
struct KilogramsStoreTests {
    private static let zone = TimeZone(identifier: "America/Chicago") ?? .gmt
    private static let start = Date(timeIntervalSince1970: 1_787_234_400)  // 2026-08-20T14:00:00Z
    private static let moment = "2026-08-20T14:03:27.123Z"
    private static let run = "00000000-0000-4000-8000-000000000001"
    private static let workout = "00000000-0000-4000-8000-000000000002"

    /// 100 kg, as typed, and the pounds it is.
    private static let typed = SetValues(pounds: 220.462_262_185, reps: 5, kilograms: 100)

    private func started(_ store: Store) throws -> Store {
        try store.startRun(of: "pillars", on: try #require(Day(iso: "2026-08-16")))
        try store.startWorkout(week: 1, sessionID: "upper", at: Self.start, in: Self.zone)
        return store
    }

    @Test func aSetLoggedOrSavedInKilogramsKeepsThemAsTyped() throws {
        let store = try started(Store(.inMemory))
        let logged = Self.start.addingTimeInterval(600)

        try store.logSet(exerciseID: "back-squat", number: 1, values: Self.typed, at: logged, in: Self.zone)
        try store.saveSets(exerciseID: "back-squat", [2: SetValues(pounds: 225.98, kilograms: 102.5)])

        let sets = try #require(try store.openWorkout()).sets
        #expect(sets.map(\.values.kilograms) == [100, 102.5])
        #expect(sets.map(\.values.pounds) == [220.462_262_185, 225.98])
    }

    /// A set typed again in pounds holds no kilograms: the write is the whole set's weight.
    @Test func aSetTypedAgainInPoundsLosesTheOldKilograms() throws {
        let store = try started(Store(.inMemory))
        try store.saveSets(exerciseID: "back-squat", [1: Self.typed])

        try store.saveSets(exerciseID: "back-squat", [1: SetValues(pounds: 225, reps: 5)])

        #expect(try #require(try store.openWorkout()).sets.map(\.values) == [SetValues(pounds: 225, reps: 5)])
    }

    /// Edit session's write and the finished workout's read keep them too.
    @Test func anEditedFinishedWorkoutKeepsThem() throws {
        let store = try started(Store(.inMemory))
        let logged = Self.start.addingTimeInterval(600)
        try store.logSet(exerciseID: "back-squat", number: 1, values: SetValues(pounds: 225), at: logged, in: Self.zone)
        let id = try #require(try store.openWorkout()?.id)
        try store.finishWorkout(at: Self.start.addingTimeInterval(3600))
        let workout = try #require(try store.finishedWorkout(id))
        var edit = try #require(SessionEdit(workout.record))
        let set = edit.sets[0]
        edit.sets = [
            LoggedSet(exerciseID: set.exerciseID, number: set.number, values: Self.typed, loggedAt: set.loggedAt)
        ]

        try store.saveWorkout(id, edit)

        #expect(try #require(try store.finishedWorkout(id)).record.sets.map(\.values) == [Self.typed])
        #expect(try store.history().runs.flatMap(\.workouts).flatMap(\.sets).map(\.values) == [Self.typed])
    }

    /// `v22` adds the columns and leaves every row before it in pounds, with none.
    @Test func v22KeepsEveryRowBeforeItInPounds() throws {
        let queue = try DatabaseQueue()
        try Migrations.migrator.migrate(queue, upTo: "v21")
        try insertWorkout(into: queue)
        try queue.write { database in
            try database.execute(
                sql: """
                    INSERT INTO workout_set (id, workout_id, exercise_id, set_number, pounds, reps, created_at,
                        updated_at)
                    VALUES ('00000000-0000-4000-8000-000000000003', ?, 'back-squat', 1, 225.5, 5, ?, ?);
                    INSERT INTO estimated_max (id, lift_id, pounds, created_at, updated_at)
                    VALUES ('00000000-0000-4000-8000-000000000004', 'back-squat', 315, ?, ?);
                    """,
                arguments: [Self.workout, Self.moment, Self.moment, Self.moment, Self.moment])
        }

        try Migrations.migrator.migrate(queue, upTo: "v22")

        let set = try #require(
            try queue.read { try Row.fetchOne($0, sql: "SELECT pounds, kilograms FROM workout_set") })
        #expect(set["pounds"] as Double == 225.5)
        #expect((set["kilograms"] as Double?) == nil)
        let max = try #require(
            try queue.read { try Row.fetchOne($0, sql: "SELECT pounds, kilograms FROM estimated_max") })
        #expect(max["pounds"] as Double == 315)
        #expect((max["kilograms"] as Double?) == nil)
    }

    /// An est. 1RM typed in kilograms keeps them; stated again in pounds, it holds none.
    @Test func anEstimatedMaxKeepsItsKilogramsUntilStatedInPounds() throws {
        let store = try Store(.inMemory)

        try store.setEstimatedMax(311.4, kilograms: 141.25, for: "back-squat")
        #expect(try store.statedMax(of: "back-squat")?.kilograms == 141.25)
        #expect(try store.estimatedMaxes() == ["back-squat": 311.4])

        try store.setEstimatedMax(315, for: "back-squat")
        let stated = try #require(try store.statedMax(of: "back-squat"))
        #expect(stated.pounds == 315 && stated.kilograms == nil)
    }

    @Test(arguments: [-0.5, 4536, 10_000])
    func aSetRefusesKilogramsNoBarHolds(kilograms: Double) throws {
        let queue = try migrated()
        #expect(throws: DatabaseError.self) { try insertSet(pounds: 100, kilograms: kilograms, into: queue) }
    }

    @Test func aSetsKilogramsNeverStandWithoutItsPounds() throws {
        let queue = try migrated()
        #expect(throws: DatabaseError.self) { try insertSet(pounds: nil, kilograms: 100, into: queue) }
        try insertSet(pounds: 220.46, kilograms: 100, into: queue)
    }

    @Test(arguments: [0, -1, 4536])
    func anEstimatedMaxRefusesKilogramsNoBarHolds(kilograms: Double) throws {
        let queue = try migrated()
        #expect(throws: DatabaseError.self) {
            try queue.write { database in
                try database.execute(
                    sql: """
                        INSERT INTO estimated_max (id, lift_id, pounds, kilograms, created_at, updated_at)
                        VALUES ('00000000-0000-4000-8000-000000000004', 'back-squat', 315, ?, ?, ?)
                        """,
                    arguments: [kilograms, Self.moment, Self.moment])
            }
        }
    }

    private func insertSet(pounds: Double?, kilograms: Double, into queue: DatabaseQueue) throws {
        try queue.write { database in
            try database.execute(
                sql: """
                    INSERT INTO workout_set (id, workout_id, exercise_id, set_number, pounds, kilograms, created_at,
                        updated_at)
                    VALUES ('00000000-0000-4000-8000-000000000003', ?, 'back-squat', 1, ?, ?, ?, ?)
                    """,
                arguments: [Self.workout, pounds, kilograms, Self.moment, Self.moment])
        }
    }

    private func insertWorkout(into queue: DatabaseQueue) throws {
        try queue.write { database in
            try database.execute(
                sql: """
                    INSERT INTO program_run (id, program_id, started_on, created_at, updated_at)
                    VALUES (?, 'pillars', '2026-08-16', ?, ?);
                    INSERT INTO workout (id, run_id, week, session_id, started_at, started_zone, created_at,
                        updated_at)
                    VALUES (?, ?, 1, 'upper-strength', ?, 'Pacific/Honolulu', ?, ?);
                    """,
                arguments: [
                    Self.run, Self.moment, Self.moment, Self.workout, Self.run, Self.moment, Self.moment, Self.moment,
                ])
        }
    }

    private func migrated() throws -> DatabaseQueue {
        let queue = try DatabaseQueue()
        try Migrations.migrator.migrate(queue)
        try insertWorkout(into: queue)
        return queue
    }
}
