import Foundation
import Testing
import Training

/// The progression prompt for a timed set (plan 2026-12-03-timed-progression; APEX README `:124`, `:128`;
/// workout-decisions `:530`, `:692`): a set time rated under its cap, every set at its time or more, is offered the
/// time plus the exercise's step in seconds ("Felt easy. Go to 1:00?"), never a weight. Accessories only, never a
/// set to failure or a distance.
struct TimedProgressionTests {
    private static let carry = Exercise(
        id: "carry", name: "Carry", countedBy: .time(clock: .hold), weight: .whole, progressionStep: 15)
    private static let plank = Exercise(id: "plank", name: "Plank", countedBy: .time(clock: .hold))
    private static let wallSit = Exercise(id: "wall-sit", name: "Wall Sit", countedBy: .time(clock: .hold))
    private static let sled = Exercise(id: "sled", name: "Sled", weight: .whole)

    /// Base (cap 8) for two weeks.
    private static let program = Program(
        id: "test",
        name: "Test",
        goal: "",
        level: "",
        line: "",
        blocks: [Program.Block("Base", weeks: 2, rpeCap: 8)],
        weekStart: .monday,
        sessions: [
            Program.Session(
                "Day",
                on: .monday,
                slots: [
                    .single(.accessory(carry, [SetWork(sets: 2, .seconds(45))])),
                    .single(.accessory(plank, [SetWork(sets: 2, .seconds(30))])),
                    .single(.accessory(wallSit, [SetWork(sets: 2, .toFailure)])),
                    .single(.accessory(sled, [SetWork(sets: 2, .meters(20))])),
                ])
        ],
        mainLifts: [],
        rests: RestLengths(mainLift: 180, accessory: 120, afterRound: 60, other: 45)
    )

    private static let start = Date(timeIntervalSince1970: 1_787_234_400)

    private func entry(
        _ id: Exercise.ID,
        _ sets: [SetValues] = [],
        rpe: Int? = nil,
        last: LastTime? = nil,
        program: Program = Self.program
    ) -> LiveWorkout.Entry? {
        let logged = sets.enumerated().map {
            LoggedSet(exerciseID: id, number: $0.offset + 1, values: $0.element, loggedAt: Self.start)
        }
        let live = LiveWorkout(
            program: program,
            session: program.sessions[0],
            record: WorkoutRecord(
                week: 1,
                sessionID: "day",
                startedAt: Self.start,
                zone: .gmt,
                sets: logged,
                ratings: rpe.map { [id: $0] } ?? [:]
            ),
            maxes: [:],
            last: last.map { [id: $0] } ?? [:]
        )
        return live.exercises.first { $0.exercise.id == id }
    }

    private static func carried(_ seconds: Int...) -> [SetValues] {
        seconds.map { SetValues(pounds: 70, seconds: $0) }
    }

    /// The carry's last time in week 1: its sets held `seconds`, at 70 lb, 75 lb, ….
    private static func lastCarry(_ seconds: [Int], rpe: Int, taken: Progression.Target? = nil) -> LastTime {
        LastTime(
            sets: Dictionary(
                uniqueKeysWithValues: seconds.enumerated().map {
                    ($0.offset + 1, SetValues(pounds: 70 + 5 * Double($0.offset), seconds: $0.element))
                }),
            rpe: rpe,
            origin: LastTime.Origin(programID: "test", week: 1, sessionID: "day"),
            taken: taken)
    }

    /// "Felt easy. Go to 1:00?": the longest set plus the step, in seconds; a time, never a weight.
    @Test func everySetAtItsTimeAndRatedUnderTheCapOffersTheStepUpInSeconds() {
        let offer = entry("carry", Self.carried(45, 45), rpe: 6)?.offer
        #expect(offer == Progression(direction: .stepUp, target: .seconds(60)))
    }

    @Test func aTimedSetShortOfItsTimeOffersNoStepUp() {
        #expect(entry("carry", Self.carried(45, 40), rpe: 6)?.offer == nil)
    }

    @Test func aRatingAtTheCapOffersNothing() {
        #expect(entry("carry", Self.carried(45, 45), rpe: 8)?.offer == nil)
    }

    /// Only bodyweight reps are left out: a bodyweight hold with a set time is asked.
    @Test func aBodyweightHoldIsAsked() {
        let offer = entry("plank", [SetValues(seconds: 30), SetValues(seconds: 30)], rpe: 6)?.offer
        #expect(offer == Progression(direction: .stepUp, target: .seconds(35)))
    }

    @Test func aSetToFailureIsNeverAsked() {
        #expect(entry("wall-sit", [SetValues(seconds: 60), SetValues(seconds: 55)], rpe: 6)?.offer == nil)
    }

    @Test func aTimedMainLiftIsNeverAsked() throws {
        let edited = ExerciseCatalog(
            programs: [Self.program],
            stored: StoredExercises(
                edited: ["carry": ExerciseFields(name: "Carry", liftType: .mainLift, progressionStep: 15)]))
        let program = try #require(edited.programs.first)
        #expect(entry("carry", Self.carried(45, 45), rpe: 6, program: program)?.offer == nil)
    }

    /// A distance's prompt is not designed (NEEDS BEN 2): none is asked.
    @Test func aDistanceIsNeverAsked() {
        let sets = [SetValues(pounds: 90, meters: 20), SetValues(pounds: 90, meters: 20)]
        #expect(entry("sled", sets, rpe: 6)?.offer == nil)
    }

    /// Down as for reps (NEEDS BEN 3): a set short of its time is a set missed, two sessions in a row.
    @Test func twoTimedSessionsShortOfTheirTimeOfferTheStepDown() {
        let last = Self.lastCarry([45, 38], rpe: 9)
        let offer = entry("carry", Self.carried(45, 40), rpe: 9, last: last)?.offer
        #expect(offer == Progression(direction: .stepDown, target: .seconds(30)))
    }

    /// A drop to no time at all is never offered: 0:15 less a step of 15 s.
    @Test func nothingUnderAStepIsOffered() {
        let last = Self.lastCarry([15, 10], rpe: 10)
        #expect(entry("carry", Self.carried(15, 10), rpe: 10, last: last)?.offer == nil)
    }

    @Test func oneShortSessionNeverDrops() {
        let last = Self.lastCarry([45, 45], rpe: 7)
        #expect(entry("carry", Self.carried(45, 40), rpe: 9, last: last)?.offer == nil)
    }

    /// ✕ keeps today's longest set: what the offer stepped from.
    @Test func theTimeSteppedFromIsTodaysLongest() {
        let offer = Progression(direction: .stepUp, target: .seconds(60))
        #expect(offer.steppedFrom(by: 15) == .seconds(45))
    }

    /// The time taken is every set's time next session (NEEDS BEN 1); the carry keeps its weights.
    @Test func theTimeTakenStartsEverySetNextSession() {
        let rows = entry("carry", last: Self.lastCarry([45, 45], rpe: 6, taken: .seconds(60)))?.rows
        #expect(rows?.map(\.values.seconds) == [60, 60])
        #expect(rows?.map(\.values.pounds) == [70, 75])
    }

    @Test func withNoTimeTakenThePlansTimeStarts() {
        let rows = entry("carry", last: Self.lastCarry([52], rpe: 6))?.rows
        #expect(rows?.map(\.values.seconds) == [45, 45])
    }

    /// An exercise added from last time starts from last time's sets, its time the one taken there (✓), its weights
    /// as they were.
    @Test func anAddedExerciseStartsFromTheTimeTaken() {
        let hang = Exercise(id: "hang", name: "Dead Hang", countedBy: .time(clock: .hold), weight: .whole)
        let live = LiveWorkout(
            program: Self.program,
            session: Self.program.sessions[0],
            record: WorkoutRecord(
                week: 1,
                sessionID: "day",
                startedAt: Self.start,
                zone: .gmt,
                changes: [WorkoutChange(exerciseID: "hang", replaces: nil, stored: hang)]),
            maxes: [:],
            last: ["hang": Self.lastCarry([45, 45], rpe: 6, taken: .seconds(60))])

        let rows = live.exercises.first { $0.exercise.id == "hang" }?.rows
        #expect(rows?.map(\.values.seconds) == [60, 60])
        #expect(rows?.map(\.values.pounds) == [70, 75])
    }
}
