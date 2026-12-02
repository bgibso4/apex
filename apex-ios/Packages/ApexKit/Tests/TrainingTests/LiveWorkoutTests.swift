import Core
import Foundation
import Testing
import Training

/// The rules of a workout in progress (workout-notes, "Logging", "Supersets"; the decisions of 2026-12-01).
struct LiveWorkoutTests {
    private static let squat = Exercise(id: "squat", name: "Squat", takesWeight: true)
    private static let row = Exercise(id: "row", name: "Row", takesWeight: true)
    private static let jump = Exercise(id: "jump", name: "Jump")
    private static let carry = Exercise(id: "carry", name: "Carry", takesWeight: true)
    private static let plank = Exercise(id: "plank", name: "Plank")

    private static let session = Program.Session(
        "Day",
        on: .monday,
        slots: [
            .single(.mainLift(squat)),
            .single(.accessory(row, [SetWork(sets: 3, .reps(8))])),
            .superset([.work(jump, [SetWork(sets: 2, .reps(5))]), .work(plank, [SetWork(sets: 2, .seconds(30))])]),
            .single(.work(carry, [SetWork(sets: 1, .meters(40))])),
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
        _ sets: [LoggedSet] = [],
        maxes: [Exercise.ID: Double] = ["squat": 300],
        last: [Exercise.ID: LastTime] = [:],
        ratings: [Exercise.ID: Int] = [:]
    ) -> LiveWorkout {
        LiveWorkout(
            program: Self.program,
            session: Self.session,
            record: WorkoutRecord(
                week: 1, sessionID: "day", startedAt: Self.start, zone: .gmt, sets: sets, ratings: ratings),
            maxes: maxes,
            last: last
        )
    }

    private func logged(_ id: String, _ number: Int, _ values: SetValues = SetValues(), minutes: Double) -> LoggedSet {
        LoggedSet(exerciseID: id, number: number, values: values, loggedAt: Self.start.addingTimeInterval(minutes * 60))
    }

    @Test func everyExerciseIsListedWithItsPlannedSets() {
        let live = workout()

        #expect(live.exercises.map(\.exercise.id) == ["squat", "row", "jump", "plank", "carry"])
        #expect(live.exercises[0].rows.map(\.values) == Array(repeating: SetValues(pounds: 240, reps: 5), count: 3))
        #expect(live.exercises[1].rows.map(\.values) == Array(repeating: SetValues(reps: 8), count: 3))
        #expect(live.exercises[3].rows.map(\.values) == [SetValues(seconds: 30), SetValues(seconds: 30)])
        #expect(live.exercises[4].rows.map(\.values) == [SetValues(meters: 40)])
        #expect(live.exercises.map(\.superset) == [nil, nil, 2, 2, nil])
    }

    /// A main lift with no est. 1RM shows its percentage and an empty weight (decision 12), and cannot be ticked.
    @Test func aMainLiftWithNoMaxHasNoWeightAndCannotBeLogged() {
        let live = workout(maxes: [:])

        #expect(live.exercises[0].rows[0].values == SetValues(reps: 5))
        #expect(!live.canLog("squat", 1))
    }

    /// 5A: a weighted exercise's first set cannot be ticked without a weight; later sets take the one logged.
    @Test func laterSetsTakeTheWeightOfTheSetLoggedBefore() {
        #expect(!workout().canLog("row", 1))

        let live = workout([logged("row", 1, SetValues(pounds: 63, reps: 8), minutes: 5)])

        #expect(live.exercises[1].rows.map(\.values.pounds) == [63, 63, 63])
        #expect(live.canLog("row", 2))
    }

    @Test func aStoredNumberWinsOverThePlan() {
        let live = workout([
            LoggedSet(exerciseID: "squat", number: 2, values: SetValues(pounds: 245, reps: 4), loggedAt: nil)
        ])

        #expect(live.exercises[0].rows[1].values == SetValues(pounds: 245, reps: 4))
        #expect(!live.exercises[0].rows[1].isLogged)
    }

    /// Edit session's Add set stores a set past the plan: it is a row, and the planned ones before it stay.
    @Test func aSetStoredPastThePlanIsARow() {
        let live = workout([logged("row", 4, SetValues(pounds: 135, reps: 8), minutes: 5)])

        #expect(live.exercises[1].rows.map(\.number) == [1, 2, 3, 4])
        #expect(live.exercises[1].rows.map(\.isLogged) == [false, false, false, true])
    }

    /// The next set is always the earliest unlogged one, even when a later one was logged out of order.
    @Test func theNextSetIsTheEarliestUnlogged() {
        let live = workout([logged("squat", 2, SetValues(pounds: 240, reps: 5), minutes: 3)])

        #expect(live.exercises[0].nextSet == 1)
        #expect(live.exercises[0].isStarted)
        #expect(!live.exercises[0].isFinished)
    }

    @Test func theCountIsOfFinishedExercisesAndFinishSaysHowManyHaveNothing() {
        let squats = (1...3).map { logged("squat", $0, SetValues(pounds: 240, reps: 5), minutes: Double($0)) }
        let live = workout(squats + [logged("row", 1, SetValues(pounds: 60, reps: 8), minutes: 9)])

        #expect(live.finishedCount == 1)
        #expect(live.notStarted == 3)
        #expect(live.finish == .left(3))
        #expect(live.firstUnfinished == "row")
    }

    @Test func finishTurnsBlueThenMoss() {
        let some = ["squat", "row", "jump", "plank", "carry"].map { logged($0, 1, minutes: 1) }
        #expect(workout(some).finish == .everyExerciseStarted)

        let all =
            (1...3).map { logged("squat", $0, minutes: 1) } + (1...3).map { logged("row", $0, minutes: 1) }
            + (1...2).flatMap { [logged("jump", $0, minutes: 1), logged("plank", $0, minutes: 1)] }
            + [logged("carry", 1, minutes: 1)]
        #expect(workout(all).finish == .everySetLogged)
        #expect(workout(all).firstUnfinished == nil)
    }

    /// One member of a superset is open at a time: the first of those with the fewest rounds logged.
    @Test func aSupersetOpensItsMembersInTurnByRound() {
        #expect(workout().openMember(ofSuperset: 2) == "jump")
        #expect(workout([logged("jump", 1, minutes: 1)]).openMember(ofSuperset: 2) == "plank")
        #expect(
            workout([logged("jump", 1, minutes: 1), logged("plank", 1, minutes: 2)]).openMember(ofSuperset: 2)
                == "jump")
    }

    @Test func aRestIsTheKindsLengthFromTheSetLoggedLast() {
        let live = workout([
            logged("squat", 1, SetValues(pounds: 240, reps: 5), minutes: 1),
            logged("row", 1, SetValues(pounds: 60, reps: 8), minutes: 4),
        ])

        let rest = live.rest(at: Self.start.addingTimeInterval(5 * 60))
        #expect(rest == LiveWorkout.Rest(exerciseID: "row", endsAt: Self.start.addingTimeInterval(6 * 60)))
        #expect(live.rest(at: Self.start.addingTimeInterval(6 * 60)) == nil)
    }

    /// A member that is not its round's last starts no rest; the last starts the round's.
    @Test func aSupersetRestsAfterItsRound() {
        let first = workout([logged("jump", 1, minutes: 1)])
        #expect(first.rest(at: Self.start.addingTimeInterval(61)) == nil)

        let round = workout([logged("jump", 1, minutes: 1), logged("plank", 1, minutes: 2)])
        #expect(
            round.rest(at: Self.start.addingTimeInterval(121))?.endsAt == Self.start.addingTimeInterval(3 * 60))
    }

    /// The set that leaves nothing to log in the workout starts no rest (Ben, 2026-12-01: "on the last exercise
    /// of a workout, we don't need a rest"). The sets before it still rest.
    @Test func theWorkoutsLastSetStartsNoRest() {
        var sets = [
            logged("squat", 1, SetValues(pounds: 240, reps: 5), minutes: 1),
            logged("squat", 2, SetValues(pounds: 240, reps: 5), minutes: 2),
            logged("squat", 3, SetValues(pounds: 240, reps: 5), minutes: 3),
            logged("row", 1, SetValues(pounds: 60, reps: 8), minutes: 4),
            logged("row", 2, SetValues(pounds: 60, reps: 8), minutes: 5),
            logged("row", 3, SetValues(pounds: 60, reps: 8), minutes: 6),
            logged("jump", 1, minutes: 7), logged("plank", 1, SetValues(seconds: 30), minutes: 8),
            logged("jump", 2, minutes: 9), logged("plank", 2, SetValues(seconds: 30), minutes: 10),
        ]
        #expect(workout(sets).rest(at: Self.start.addingTimeInterval(10 * 60)) != nil)

        sets.append(logged("carry", 1, SetValues(pounds: 70, meters: 40), minutes: 11))

        #expect(workout(sets).latestRest == nil)
    }

    @Test func aSkippedRestIsNone() {
        let skipped = LoggedSet(
            exerciseID: "row",
            number: 1,
            values: SetValues(pounds: 60, reps: 8),
            loggedAt: Self.start,
            restSkipped: true
        )

        #expect(workout([skipped]).rest(at: Self.start) == nil)
    }

    @Test func anythingElseRestsItsOwnLength() {
        let live = workout([logged("carry", 1, SetValues(pounds: 88, meters: 40), minutes: 0)])

        #expect(live.rest(at: Self.start)?.endsAt == Self.start.addingTimeInterval(45))
    }

    /// A test week's heavy single is one rep (issue 152, 10): the row shows 1 and logs it with its weight.
    @Test func aTestWeeksHeavySingleIsLoggedWithItsWeight() {
        let program = Program(
            id: "test",
            name: "Test",
            goal: "",
            level: "",
            line: "",
            blocks: [Program.Block("Test", weeks: 1)],
            weekStart: .monday,
            sessions: [Program.Session("Day", on: .monday, slots: [.single(.mainLift(Self.squat))])],
            mainLifts: [MainLift(Self.squat, weeks: [.test])]
        )
        let session = program.sessions[0]
        func live(_ sets: [LoggedSet]) -> LiveWorkout {
            LiveWorkout(
                program: program,
                session: session,
                record: WorkoutRecord(week: 1, sessionID: "day", startedAt: Self.start, zone: .gmt, sets: sets),
                maxes: ["squat": 300]
            )
        }

        #expect(live([]).exercises[0].rows[0].values.reps == 1)
        #expect(!live([]).canLog("squat", 1))
        let weighed = LoggedSet(
            exerciseID: "squat", number: 1, values: SetValues(pounds: 315, reps: 1), loggedAt: nil)
        #expect(live([weighed]).canLog("squat", 1))
    }

    /// 5A: once an accessory has been done, its weights start from the last time's, set by set.
    @Test func anAccessoryStartsFromItsLastTime() {
        let last = LastTime(sets: [1: SetValues(pounds: 160, reps: 8), 2: SetValues(pounds: 155, reps: 8)], rpe: 8)

        let live = workout(last: ["row": last])

        #expect(live.exercises[1].rows.map(\.values.pounds) == [160, 155, 155])
        #expect(live.exercises[1].last == last)
        #expect(live.canLog("row", 1))
    }

    /// A weight entered today wins over the last time's, for its set and every later one.
    @Test func aWeightEnteredTodayCarriesOverTheLastTimes() {
        let last = LastTime(sets: [1: SetValues(pounds: 160, reps: 8)], rpe: nil)

        let live = workout([logged("row", 1, SetValues(pounds: 165, reps: 8), minutes: 5)], last: ["row": last])

        #expect(live.exercises[1].rows.map(\.values.pounds) == [165, 165, 165])
    }

    /// A main lift's weight is the program's, from the est. 1RM: never the last time's.
    @Test func aMainLiftIgnoresItsLastTime() {
        let last = LastTime(sets: [1: SetValues(pounds: 200, reps: 5)], rpe: nil)

        #expect(workout(last: ["squat": last]).exercises[0].rows[0].values.pounds == 240)
        #expect(workout(maxes: [:], last: ["squat": last]).exercises[0].rows[0].values.pounds == nil)
    }

    @Test func anExerciseCarriesItsRating() {
        let live = workout(ratings: ["row": 7])

        #expect(live.exercises[1].rpe == 7)
        #expect(live.exercises[0].rpe == nil)
    }

    /// One answer to "is this set the PR", for the live card, its haptic and Session detail alike.
    @Test func onlyTheRecordSetIsTheRecord() {
        let sets = [
            logged("row", 1, SetValues(pounds: 60, reps: 8), minutes: 0),
            logged("row", 2, SetValues(pounds: 70, reps: 8), minutes: 4),
        ]
        let live = LiveWorkout(
            program: Self.program,
            session: Self.session,
            record: WorkoutRecord(week: 1, sessionID: "day", startedAt: Self.start, zone: .gmt, sets: sets),
            maxes: ["squat": 300],
            histories: ["row": LiftHistory(heaviest: [8: 65])]
        )

        #expect(live.exercises[1].isRecord(2))
        #expect(!live.exercises[1].isRecord(1))
        #expect(!live.exercises[1].isRecord(3))
        #expect(!live.exercises[0].isRecord(1))
    }

    /// A rest reaches zero once, as it runs out: never for a skipped rest, and never when the latest rest becomes
    /// another (a set un-logged makes an older rest, long over, the latest).
    @Test func aRestReachesZeroOnlyAsItRunsOut() {
        let first = logged("row", 1, SetValues(pounds: 60, reps: 8), minutes: 0)
        let second = logged("row", 2, SetValues(pounds: 60, reps: 8), minutes: 4)
        let live = workout([first, second])
        let running = live.restClock(at: Self.start.addingTimeInterval(5 * 60))
        let over = live.restClock(at: Self.start.addingTimeInterval(6 * 60))
        #expect(over.reachedZero(since: running))
        #expect(!over.reachedZero(since: over))

        let unlogged = workout([first]).restClock(at: Self.start.addingTimeInterval(5 * 60))
        #expect(unlogged.ranOut)
        #expect(!unlogged.reachedZero(since: running))

        let skipped = LoggedSet(
            exerciseID: "row",
            number: 1,
            values: SetValues(pounds: 60, reps: 8),
            loggedAt: Self.start,
            restSkipped: true
        )
        #expect(workout([skipped]).restClock(at: Self.start.addingTimeInterval(6 * 60)).rest == nil)
    }

    /// A set skipped last time: each set starts from its own number's, and one with none from the set before it.
    @Test func aSetSkippedLastTimeLeavesTheOthersInTheirPlaces() {
        let last = LastTime(sets: [1: SetValues(pounds: 150, reps: 8), 3: SetValues(pounds: 160, reps: 8)], rpe: nil)

        #expect(workout(last: ["row": last]).exercises[1].rows.map(\.values.pounds) == [150, 150, 160])
    }
}
