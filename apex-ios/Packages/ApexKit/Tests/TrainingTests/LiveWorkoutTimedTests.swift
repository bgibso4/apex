import Foundation
import Testing
import Training

/// Timed sets in a workout in progress (APEX README, "Workout session, timed sets"; workout-notes, "Timed sets"):
/// one set runs at a time, a set time counts down from ▶, and no rest shows while one runs.
struct LiveWorkoutTimedTests {
    private static let carry = Exercise(id: "carry", name: "Carry", countedBy: .time(clock: .hold), weight: .whole)
    private static let plank = Exercise(id: "plank", name: "Plank", countedBy: .time(clock: .hold))
    private static let run = Exercise(id: "run", name: "Run")
    private static let row = Exercise(id: "row", name: "Row")

    private static let session = Program.Session(
        "Day",
        on: .monday,
        slots: [
            .single(.work(row, [SetWork(sets: 2, .reps(8))])),
            .single(.work(plank, [SetWork(sets: 3, .seconds(45))])),
            .single(.work(carry, [SetWork(sets: 2, .seconds(40))])),
            .single(.work(run, [SetWork(sets: 1, .seconds(1800))])),
        ])

    private static let program = Program(
        id: "test",
        name: "Test",
        goal: "",
        level: "",
        line: "",
        blocks: [Program.Block("Base", weeks: 1)],
        weekStart: .monday,
        sessions: [session],
        rests: RestLengths(mainLift: 180, accessory: 120, afterRound: 60, other: 60)
    )

    private static let start = Date(timeIntervalSince1970: 1_787_234_400)

    private func moment(_ seconds: Double) -> Date { Self.start.addingTimeInterval(seconds) }

    private func workout(_ sets: [LoggedSet] = [], timer: WorkoutTimer? = nil) -> LiveWorkout {
        LiveWorkout(
            program: Self.program,
            session: Self.session,
            record: WorkoutRecord(
                week: 1, sessionID: "day", startedAt: Self.start, zone: .gmt, sets: sets, timer: timer),
            maxes: [:]
        )
    }

    private func entry(_ id: String, in live: LiveWorkout) throws -> LiveWorkout.Entry {
        try #require(live.exercises.first { $0.exercise.id == id })
    }

    /// Sets of seconds on an exercise with a timing are clocked; a run with none stays a tick (the Easy Run).
    @Test func aTimedExerciseIsClockedAndARunIsNot() throws {
        let live = workout()

        #expect(try entry("plank", in: live).takesSeconds)
        #expect(try entry("plank", in: live).isClocked)
        #expect(try entry("run", in: live).takesSeconds)
        #expect(try entry("run", in: live).isClocked == false)
        #expect(try entry("row", in: live).takesSeconds == false)
    }

    /// ▶ starts the earliest set not logged, and nothing while another runs.
    @Test func onlyTheNextSetStartsAndOneAtATime() {
        let live = workout()

        #expect(live.canStart("plank", 1))
        #expect(live.canStart("plank", 2) == false)
        #expect(live.canStart("row", 1) == false)
        #expect(live.canStart("run", 1) == false)

        let running = workout(timer: WorkoutTimer(exerciseID: "plank", number: 1, startedAt: moment(10)))
        #expect(running.canStart("plank", 1) == false)
    }

    /// A weighted timed set waits for its weight, as any weighted set does.
    @Test func aCarryWithNoWeightCannotStart() {
        #expect(workout().canStart("carry", 1) == false)
        let weighed = workout([
            LoggedSet(exerciseID: "carry", number: 1, values: SetValues(pounds: 70, seconds: 40), loggedAt: nil)
        ])
        #expect(weighed.canStart("carry", 1))
    }

    /// The set running ends its set time after ▶: the set's own time, as entered.
    @Test func theRunningSetEndsItsTimeAfterItStarted() {
        let edited = workout(
            [LoggedSet(exerciseID: "plank", number: 1, values: SetValues(seconds: 50), loggedAt: nil)],
            timer: WorkoutTimer(exerciseID: "plank", number: 1, startedAt: moment(10)))

        let running = LiveWorkout.Running(exerciseID: "plank", number: 1, seconds: 50, startedAt: moment(10))
        #expect(edited.running == running)
        #expect(running.endsAt == moment(60))
        #expect(workout().running == nil)
    }

    /// A set to failure has no cap: it never runs out, and stopped it logs the whole seconds held, then.
    @Test func aSetToFailureRunsUncapped() {
        let running = LiveWorkout.Running(exerciseID: "plank", number: 1, seconds: nil, startedAt: moment(10))

        #expect(running.endsAt == nil)
        #expect(running.secondsDone(at: moment(10).addingTimeInterval(612.7)) == 612)
        #expect(running.stopped(at: moment(10).addingTimeInterval(90)) == (moment(10).addingTimeInterval(90), 90))
        #expect(running.stopped(at: moment(5)).seconds == 1)
    }

    /// Stopped early it logs the whole seconds done, at least 1; never more than its set time.
    @Test(arguments: [(0.4, 1), (12.9, 12), (45, 45), (300, 45)])
    func secondsDoneAreWholeSecondsUpToTheSetTime(after: Double, done: Int) throws {
        let live = workout(timer: WorkoutTimer(exerciseID: "plank", number: 1, startedAt: moment(10)))

        #expect(try #require(live.running).secondsDone(at: moment(10 + after)) == done)
    }

    /// A workout that ends while the set runs (issue 152, item 17): it is logged at the end, never before ▶ and
    /// never after it ran out, with the seconds done then.
    @Test(arguments: [(-30.0, 10.0, 1), (12.9, 22.9, 12), (300, 55, 45)])
    func aSetStoppedByTheEndIsLoggedWithinItsTime(after: Double, loggedAfter: Double, done: Int) throws {
        let running = try #require(
            workout(timer: WorkoutTimer(exerciseID: "plank", number: 1, startedAt: moment(10))).running)

        let stopped = running.stopped(at: moment(10 + after))
        #expect(stopped.moment == moment(loggedAfter))
        #expect(stopped.seconds == done)
    }

    /// Workout complete's record: finished with the set running logged as the store logs it, the timer gone.
    @Test func aRecordFinishedWhileASetRunsHasItLogged() throws {
        let kept = LoggedSet(exerciseID: "carry", number: 1, values: SetValues(pounds: 70, seconds: 45), loggedAt: nil)
        let record = WorkoutRecord(
            week: 1,
            sessionID: "day",
            startedAt: Self.start,
            zone: .gmt,
            sets: [kept],
            timer: WorkoutTimer(exerciseID: "carry", number: 1, startedAt: moment(10))
        )
        let running = try #require(
            LiveWorkout(program: Self.program, session: Self.session, record: record, maxes: [:]).running)

        let finished = record.finished(at: moment(30), running: running)

        #expect(
            finished.sets == [
                LoggedSet(
                    exerciseID: "carry", number: 1, values: SetValues(pounds: 70, seconds: 20), loggedAt: moment(30))
            ])
        #expect(finished.timer == nil)
        #expect(record.finished(at: moment(30)).sets == [kept])
        // Finished before ▶ (Finish as it is): it ends at the set it logs, never before.
        #expect(record.finished(at: moment(5), running: running).finishedAt == moment(10))
    }

    /// The set it logs is its exercise's start, as the store has it: that exercise's answer and skip reason go,
    /// another's stay (the review of #179).
    @Test func aRecordFinishedWhileASetRunsDropsItsExercisesReasonAndAnswer() throws {
        let answer = ProgressionAnswer(Progression(direction: .stepUp, pounds: 170), taken: true)
        let record = WorkoutRecord(
            week: 1,
            sessionID: "day",
            startedAt: Self.start,
            zone: .gmt,
            sets: [
                LoggedSet(exerciseID: "carry", number: 1, values: SetValues(pounds: 70, seconds: 45), loggedAt: nil)
            ],
            timer: WorkoutTimer(exerciseID: "carry", number: 1, startedAt: moment(10)),
            answers: ["carry": answer, "row": answer],
            skipReasons: ["carry": .itHurt, "row": .machineBusy]
        )
        let running = try #require(
            LiveWorkout(program: Self.program, session: Self.session, record: record, maxes: [:]).running)

        let finished = record.finished(at: moment(30), running: running)

        #expect(finished.answers == ["row": answer])
        #expect(finished.skipReasons == ["row": .machineBusy])
    }

    /// The rest of the set before is not shown while a set runs: ▶ ends it (the live demo clears it).
    @Test func noRestRunsWhileASetRuns() {
        let logged = LoggedSet(exerciseID: "row", number: 1, values: SetValues(reps: 8), loggedAt: moment(0))

        #expect(workout([logged]).rest(at: moment(5)) != nil)
        let running = workout([logged], timer: WorkoutTimer(exerciseID: "plank", number: 1, startedAt: moment(3)))
        #expect(running.rest(at: moment(5)) == nil)
    }
}
