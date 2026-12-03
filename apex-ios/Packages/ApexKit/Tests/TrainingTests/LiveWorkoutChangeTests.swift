import Core
import Foundation
import Testing
import Training

/// Swap and Add exercise in the live workout (plan 2026-12-02-live-card-actions, section 5): a swapped-in exercise
/// takes the planned one's place and work, an added one is a slot of its own.
struct LiveWorkoutChangeTests {
    private static let squat = Exercise(id: "squat", name: "Squat", takesWeight: true)
    private static let row = Exercise(id: "row", name: "Row", takesWeight: true)
    private static let pullUp = Exercise(id: "pull-up", name: "Pull-Up")
    private static let goblet = Exercise(id: "goblet-squat", name: "Goblet Squat", takesWeight: true)
    private static let dumbbellRow = Exercise(id: "dumbbell-row", name: "Dumbbell Row", takesWeight: true)
    private static let sled = Exercise(id: "sled", name: "Sled Push", takesWeight: true)

    private static let session = Program.Session(
        "Day",
        on: .monday,
        slots: [
            .single(.mainLift(squat)),
            .single(.accessory(row, [SetWork(sets: 3, .reps(8))])),
            .single(.work(pullUp, [SetWork(sets: 2, .reps(5))])),
        ])

    private static let program = Program(
        id: "test",
        name: "Test",
        goal: "",
        level: "",
        line: "",
        blocks: [Program.Block("Base", weeks: 1, rpeCap: 8)],
        weekStart: .monday,
        sessions: [session],
        mainLifts: [MainLift(squat, weeks: [.sets(3, reps: 5, percent: 80)])],
        rests: RestLengths(mainLift: 180, accessory: 120, afterRound: 60, other: 45)
    )

    private static let start = Date(timeIntervalSince1970: 1_787_234_400)

    private func workout(
        _ changes: [WorkoutChange], order: [Exercise.ID] = [], last: [Exercise.ID: LastTime] = [:]
    ) -> LiveWorkout {
        LiveWorkout(
            program: Self.program,
            session: Self.session,
            record: WorkoutRecord(
                week: 1, sessionID: "day", startedAt: Self.start, zone: .gmt, order: order, changes: changes),
            maxes: ["squat": 300],
            last: last
        )
    }

    private func swap(_ planned: Exercise, for exercise: Exercise) -> WorkoutChange {
        WorkoutChange(exerciseID: exercise.id, replaces: planned.id, stored: exercise)
    }

    private func add(_ exercise: Exercise) -> WorkoutChange {
        WorkoutChange(exerciseID: exercise.id, replaces: nil, stored: exercise)
    }

    @Test func aSwappedInExerciseTakesThePlannedOnesPlaceAndWork() throws {
        let live = workout([swap(Self.row, for: Self.dumbbellRow)])
        #expect(live.exercises.map(\.exercise.id) == ["squat", "dumbbell-row", "pull-up"])
        let entry = live.exercises[1]
        #expect(entry.replaced == Self.row)
        #expect(entry.kind == .accessory)
        #expect(entry.planned.sets == 3)
        #expect(entry.planned.amount == .reps(8))
        #expect(entry.planned.rpeCap == 8)
        #expect(!entry.isAdded)
    }

    @Test func aSwappedInMainLiftsWeightIsItsOwnLastTimeNeverAShareOfTheOtherLifts() throws {
        let last = LastTime(sets: [1: SetValues(pounds: 70, reps: 10)], rpe: nil)
        let live = workout([swap(Self.squat, for: Self.goblet)], last: ["goblet-squat": last])
        let entry = live.exercises[0]
        #expect(entry.kind == .mainLift)
        #expect(entry.planned.percent == nil)
        #expect(entry.rows.map(\.values.pounds) == [70, 70, 70])
        #expect(entry.rows.map(\.values.reps) == [5, 5, 5])
    }

    @Test func anAddedExerciseNeverDoneIsThreeSetsToFillIn() throws {
        let live = workout([add(Self.sled)])
        let entry = try #require(live.exercises.last)
        #expect(entry.exercise == Self.sled)
        #expect(entry.isAdded)
        #expect(entry.replaced == nil)
        #expect(entry.rows.count == 3)
        #expect(entry.rows.allSatisfy { $0.values == SetValues() })
        #expect(!live.canLog("sled", 1))
    }

    @Test func anAddedExerciseStartsFromItsLastTimeSetBySet() throws {
        let last = LastTime(
            sets: [1: SetValues(pounds: 120, reps: 10), 2: SetValues(pounds: 120, reps: 8)], rpe: 8)
        let live = workout([add(Self.sled)], last: ["sled": last])
        let entry = try #require(live.exercises.last)
        #expect(entry.rows.map(\.values) == [SetValues(pounds: 120, reps: 10), SetValues(pounds: 120, reps: 8)])
        #expect(entry.offer == nil)
    }

    @Test func anAddedExerciseTakesThePlaceTheOrderGivesIt() {
        let live = workout([add(Self.sled)], order: ["squat", "sled", "row", "pull-up"])
        #expect(live.exercises.map(\.exercise.id) == ["squat", "sled", "row", "pull-up"])
    }

    @Test func aChangeOfAnExerciseThisBuildDoesNotKnowIsLeftOut() {
        let live = workout([WorkoutChange(exerciseID: "unknown", replaces: "row")])
        #expect(live.exercises.map(\.exercise.id) == ["squat", "row", "pull-up"])
    }
}
