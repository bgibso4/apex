import Core
import Foundation
import Testing

@testable import Training

/// The old app's Add exercise (`set_logs.is_adhoc`; it had no swap): an exercise logged in a session that does not
/// plan it comes over as one added to that workout, as the live Add exercise keeps it, so Session detail, its set
/// counts and History draw it (completeness audit NEW 2, plan 2026-12-04-import-added-exercises). Made-up rows shaped
/// like the old schema: never Ben's data.
struct CarryOverAddedExercisesTests {
    private typealias Rows = CarryOverTests

    /// Rows of `exercise` numbered from 1, each logged a minute after the last from `first`.
    private static func sets(_ exercise: String, _ count: Int, from first: Int) -> [OldRecords.SetLog] {
        (1...count).map {
            Rows.set($0, exercise: exercise, loggedAt: "2026-08-09T23:\(first + $0):00.000Z")
        }
    }

    private static func planned(in workout: WorkoutRecord) throws -> Set<Exercise.ID> {
        let program = try #require(Program.builtIn.first { $0.id == "pillars" })
        let session = try #require(program.sessions.first { $0.id == workout.place?.sessionID })
        return Set(session.exercises.map(\.exercise.id))
    }

    @Test func aBuiltInExerciseTheSessionDoesNotPlanComesOverAddedWithWhatWasDone() throws {
        let old = OldRecords(
            programs: [Rows.run()],
            sessions: [Rows.session()],
            sets: [Rows.set(1), Rows.set(2)] + Self.sets("lat_pulldown", 3, from: 0))

        let workout = try #require(CarryOver(old, zone: Rows.zone).runs.first?.workouts.first)

        #expect(try !Self.planned(in: workout).contains("lat-pulldown"))
        #expect(
            workout.changes == [
                WorkoutChange(
                    exerciseID: "lat-pulldown",
                    replaces: nil,
                    plan: WorkoutChange.Plan(sets: 3, kind: .reps, amount: 5))
            ])
    }

    /// An exercise this build lacks is made from the old library (issue 234) and added to the workout it was done in.
    @Test func anExerciseThisBuildLacksIsAddedToItsWorkoutToo() throws {
        let old = OldRecords(
            programs: [Rows.run()],
            sessions: [Rows.session()],
            sets: [Rows.set(1)] + Self.sets("jump_lunges", 3, from: 0))
        var next = 0
        let carried = CarryOver(old, zone: Rows.zone) {
            next += 1
            return "made-\(next)"
        }

        let added = try #require(carried.added.first)
        let workout = try #require(carried.runs.first?.workouts.first)

        #expect(workout.changes.map(\.exerciseID) == [added.id])
        #expect(workout.changes.map(\.replaces) == [nil])
    }

    /// Two added exercises come in the order they were first done; a planned one is never a change.
    @Test func addedExercisesComeInTheOrderTheyWereFirstDone() throws {
        let old = OldRecords(
            programs: [Rows.run()],
            sessions: [Rows.session()],
            sets: Self.sets("leg_extension", 2, from: 10) + Self.sets("lat_pulldown", 2, from: 0) + [Rows.set(1)])
        var next = 0
        let carried = CarryOver(old, zone: Rows.zone) {
            next += 1
            return "made-\(next)"
        }

        let workout = try #require(carried.runs.first?.workouts.first)

        #expect(workout.changes.map(\.exerciseID) == ["lat-pulldown", try #require(carried.added.first?.id)])
        #expect(carried.report.written.addedToWorkouts == 2)
        #expect(carried.report.lines.contains("2 exercises added mid-workout"))
    }

    /// "Planned" is the week's plan, as the workout is drawn (`Program.planned(_:inWeek:)`): an exercise its session
    /// lists only for week 1, done in week 2, is an add there.
    @Test func anExerciseTheWeekDoesNotPlanIsAnAddThoughItsSessionListsIt() throws {
        let pulldown = Exercise(id: "lat-pulldown", name: "Lat Pulldown", takesWeight: true)
        let program = Program(
            id: "pillars",
            name: "Pillars",
            goal: "",
            level: "",
            line: "",
            blocks: [Program.Block("Base", weeks: 2, rpeCap: 8)],
            weekStart: .sunday,
            sessions: [
                Program.Session(
                    "Day",
                    on: .sunday,
                    slots: [.single(.accessory(pulldown, [SetWork(sets: 3, .reps(8))]))])
            ],
            mainLifts: [],
            rests: RestLengths(mainLift: 180, accessory: 120, afterRound: 60, other: 45))
        let old = OldRecords(
            programs: [Rows.run()],
            sessions: [Rows.session(week: 2)],
            sets: Self.sets("lat_pulldown", 2, from: 0))

        let workout = try #require(CarryOver(old, programs: [program], zone: Rows.zone).runs.first?.workouts.first)

        #expect(workout.changes.map(\.exerciseID) == ["lat-pulldown"])
    }
}
