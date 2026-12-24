import Core
import Foundation
import Testing
import Training

/// Swap and Add exercise in the live workout (plan 2026-12-02-live-card-actions, section 5): a swapped-in exercise
/// takes the planned one's place and work, an added one is a slot of its own.
struct LiveWorkoutChangeTests {
    private static let squat = Exercise(id: "squat", name: "Squat", weight: .whole)
    private static let row = Exercise(id: "row", name: "Row", weight: .whole)
    private static let pullUp = Exercise(id: "pull-up", name: "Pull-Up")
    private static let goblet = Exercise(id: "goblet-squat", name: "Goblet Squat", weight: .whole)
    private static let dumbbellRow = Exercise(id: "dumbbell-row", name: "Dumbbell Row", weight: .whole)
    private static let sled = Exercise(id: "sled", name: "Sled Push", weight: .whole)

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
        _ changes: [WorkoutChange],
        order: [Exercise.ID] = [],
        last: [Exercise.ID: LastTime] = [:],
        sets: [LoggedSet] = [],
        setCounts: [Exercise.ID: Int] = [:]
    ) -> LiveWorkout {
        LiveWorkout(
            program: Self.program,
            session: Self.session,
            record: WorkoutRecord(
                week: 1,
                sessionID: "day",
                startedAt: Self.start,
                zone: .gmt,
                sets: sets,
                order: order,
                changes: changes,
                setCounts: setCounts
            ),
            maxes: ["squat": 300],
            last: last)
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

    /// What Add planned is kept with the change, so a workout read without last time (Workout complete, History,
    /// Session detail, Home's resume card) plans it as the live screen did: 4 timed sets, never 3 of reps.
    @Test func anAddedExercisesPlanIsTheOneKeptWithTheChangeWithOrWithoutLastTime() throws {
        let plan = WorkoutChange.Plan(sets: 4, kind: .seconds, amount: 30)
        let sets = (1...4).map {
            LoggedSet(exerciseID: "sled", number: $0, values: SetValues(seconds: 30), loggedAt: Self.start)
        }
        let record = WorkoutRecord(
            week: 1,
            sessionID: "day",
            startedAt: Self.start,
            zone: .gmt,
            finishedAt: Self.start + 3_600,
            sets: sets,
            changes: [WorkoutChange(exerciseID: "sled", replaces: nil, stored: Self.sled, plan: plan)]
        )
        let live = LiveWorkout(program: Self.program, session: Self.session, record: record, maxes: [:])
        let entry = try #require(live.exercises.last)
        let otherLast = ["sled": LastTime(sets: [1: SetValues(reps: 8)], rpe: nil)]
        let withLast = LiveWorkout(
            program: Self.program, session: Self.session, record: record, maxes: [:], last: otherLast)
        #expect(withLast.exercises.last?.planned == entry.planned)
        #expect(entry.planned.sets == 4)
        #expect(entry.planned.amount == .seconds(30))
        #expect(entry.isFinished)
        let summary = try #require(
            WorkoutSummary(program: Self.program, session: Self.session, record: record, histories: [:]))
        #expect(summary.setsPlanned == live.exercises.flatMap(\.rows).count)
        #expect(summary.added.map(\.sets) == [4])
    }

    /// An add kept before `v20` has no plan: it is worked out from last time, as it was before.
    @Test func anAddedExerciseWithNoPlanKeptIsPlannedFromLastTime() throws {
        let last = LastTime(sets: [1: SetValues(seconds: 45), 2: SetValues(seconds: 40)], rpe: nil)
        let live = workout([add(Self.sled)], last: ["sled": last])
        let entry = try #require(live.exercises.last)
        #expect(entry.planned.sets == 2)
        #expect(entry.planned.amount == .seconds(45))
    }

    @Test func anAddedExercisesPlanIsWorkedOutFromLastTime() {
        let last = LastTime(sets: [1: SetValues(seconds: 45), 2: SetValues(seconds: 40)], rpe: nil)
        #expect(WorkoutChange.Plan(last: last) == WorkoutChange.Plan(sets: 2, kind: .seconds, amount: 45))
        #expect(WorkoutChange.Plan(last: nil) == WorkoutChange.Plan(sets: 3, kind: .reps, amount: 0))
    }

    /// The catalogue page's step 3: a never-done exercise starts as it says it is counted, its sets to fill in.
    @Test func aNeverDoneExerciseIsPlannedAsItIsCounted() {
        func plan(_ countedBy: Exercise.CountedBy) -> WorkoutChange.Plan {
            WorkoutChange.Plan(last: nil, countedBy: countedBy)
        }
        #expect(plan(.time(clock: .hold)) == WorkoutChange.Plan(sets: 3, kind: .seconds, amount: 0))
        #expect(plan(.distance) == WorkoutChange.Plan(sets: 3, kind: .meters, amount: 0))
        #expect(plan(.reps) == WorkoutChange.Plan(sets: 3, kind: .reps, amount: 0))
        // A plan keeps no round (`workout_change` checks its kind): a round is filled in as reps.
        #expect(plan(.round) == WorkoutChange.Plan(sets: 3, kind: .reps, amount: 0))
        // Last time wins over how it is counted now.
        let last = LastTime(sets: [1: SetValues(reps: 8)], rpe: nil)
        #expect(
            WorkoutChange.Plan(last: last, countedBy: .distance) == WorkoutChange.Plan(sets: 1, kind: .reps, amount: 8))
    }

    @Test func anAddedExerciseTakesThePlaceTheOrderGivesIt() {
        let live = workout([add(Self.sled)], order: ["squat", "sled", "row", "pull-up"])
        #expect(live.exercises.map(\.exercise.id) == ["squat", "sled", "row", "pull-up"])
    }

    @Test func aChangeOfAnExerciseThisBuildDoesNotKnowIsLeftOut() {
        let live = workout([WorkoutChange(exerciseID: "unknown", replaces: "row")])
        #expect(live.exercises.map(\.exercise.id) == ["squat", "row", "pull-up"])
    }

    // MARK: Edit sets' count (plan 2026-12-03-edit-sets)

    private func entry(_ live: LiveWorkout, _ id: Exercise.ID) throws -> LiveWorkout.Entry {
        try #require(live.exercises.first { $0.exercise.id == id })
    }

    /// The stored count stands in for the plan's, up or down: the rows, the tally and Workout complete follow it.
    @Test func theStoredCountStandsInForThePlans() throws {
        let live = workout([], setCounts: ["row": 5, "squat": 2])
        #expect(try entry(live, "row").planned.sets == 5)
        #expect(try entry(live, "row").rows.map(\.number) == [1, 2, 3, 4, 5])
        #expect(try entry(live, "squat").rows.count == 2)
        #expect(try entry(live, "pull-up").rows.count == 2)
    }

    /// A set past the plan with no row is planned as the others: the plan's reps, the weight carried on.
    @Test func aSetPastThePlanIsPlannedAsTheOthers() throws {
        let logged = LoggedSet(
            exerciseID: "row", number: 3, values: SetValues(pounds: 165, reps: 8), loggedAt: Self.start)
        let live = workout([], sets: [logged], setCounts: ["row": 4])
        let fourth = try #require(try entry(live, "row").rows.last)
        #expect(fourth.number == 4)
        #expect(fourth.values == SetValues(pounds: 165, reps: 8))
        #expect(!fourth.isLogged)
    }

    /// Every set logged of a count lowered below the plan finishes the exercise.
    @Test func aCountLoweredToTheSetsLoggedFinishesTheExercise() throws {
        let logged = (1...2).map {
            LoggedSet(exerciseID: "row", number: $0, values: SetValues(pounds: 165, reps: 8), loggedAt: Self.start)
        }
        #expect(try !entry(workout([], sets: logged), "row").isFinished)
        #expect(try entry(workout([], sets: logged, setCounts: ["row": 2]), "row").isFinished)
    }

    /// A swapped-in or added exercise follows its count too.
    @Test func aSwappedInOrAddedExerciseFollowsItsCount() throws {
        let live = workout(
            [swap(Self.row, for: Self.dumbbellRow), add(Self.sled)], setCounts: ["dumbbell-row": 1, "sled": 4])
        #expect(try entry(live, "dumbbell-row").rows.count == 1)
        #expect(try entry(live, "sled").rows.count == 4)
    }

    /// A built-in of the library that no program holds (Landmine Press) is known by its id alone, added or swapped
    /// in: the store keeps no row for it, so nothing comes with the change.
    @Test func aLibraryExerciseNoProgramHoldsIsAddedAndSwappedIn() throws {
        let live = workout([
            WorkoutChange(exerciseID: "landmine-press", replaces: nil),
            WorkoutChange(exerciseID: "chin-up", replaces: "row"),
        ])
        #expect(try entry(live, "landmine-press").planned.exercise.name == "Landmine Press")
        #expect(try entry(live, "chin-up").planned.exercise.name == "Chin-up")
    }
}
