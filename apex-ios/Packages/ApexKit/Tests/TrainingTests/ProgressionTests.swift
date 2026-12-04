import Foundation
import Testing
import Training

/// The progression prompt (APEX README, "when the progression prompt shows"; workout-notes, "The progression
/// prompt"; plan 2026-12-01-workout-finishing, 6c): who is asked, Up, Down, the weight, and next session's weight.
struct ProgressionTests {
    private static let squat = Exercise(id: "squat", name: "Squat", takesWeight: true)
    private static let row = Exercise(id: "row", name: "Row", takesWeight: true)
    private static let curl = Exercise(id: "curl", name: "Curl", takesWeight: true)
    private static let dip = Exercise(id: "dip", name: "Dip")
    private static let carry = Exercise(id: "carry", name: "Carry", takesWeight: true, timing: .hold)

    private static let session = Program.Session(
        "Day",
        on: .monday,
        slots: [
            .single(.mainLift(squat)),
            .single(
                .accessory(row, [SetWork(sets: 3, .reps(8)), SetWork(sets: 3, .reps(10)), SetWork(sets: 2, .reps(8))])),
            .single(.work(curl, [SetWork(sets: 2, .reps(12))])),
            .single(.accessory(dip, [SetWork(sets: 2, .reps(10))])),
            .single(.accessory(carry, [SetWork(sets: 2, .seconds(30))])),
        ])

    /// Week 1 and 2 are Base (cap 8); week 3 is a deload.
    private static let program = Program(
        id: "test",
        name: "Test",
        goal: "",
        level: "",
        line: "",
        blocks: [
            Program.Block("Base", weeks: 2, rpeCap: 8), Program.Block("Deload", weeks: 1, deloadLast: true, rpeCap: 8),
        ],
        weekStart: .monday,
        sessions: [session],
        mainLifts: [MainLift(squat, weeks: [.sets(3, reps: 5, percent: 80)])],
        rests: RestLengths(mainLift: 180, accessory: 120, afterRound: 60, other: 45)
    )

    private static let start = Date(timeIntervalSince1970: 1_787_234_400)

    private func workout(
        week: Int = 1,
        _ sets: [String: [SetValues]],
        ratings: [Exercise.ID: Int],
        last: [Exercise.ID: LastTime] = [:],
        answers: [Exercise.ID: ProgressionAnswer] = [:],
        setCounts: [Exercise.ID: Int] = [:],
        program: Program = Self.program
    ) -> LiveWorkout {
        let logged = sets.flatMap { id, values in
            values.enumerated().map { index, value in
                LoggedSet(exerciseID: id, number: index + 1, values: value, loggedAt: Self.start)
            }
        }
        return LiveWorkout(
            program: program,
            session: program.sessions[0],
            record: WorkoutRecord(
                week: week,
                sessionID: "day",
                startedAt: Self.start,
                zone: .gmt,
                sets: logged,
                ratings: ratings,
                answers: answers,
                setCounts: setCounts
            ),
            maxes: ["squat": 300],
            last: last
        )
    }

    private func entry(_ live: LiveWorkout, _ id: String) -> LiveWorkout.Entry? {
        live.exercises.first { $0.exercise.id == id }
    }

    private static func sets(_ pounds: Double, _ reps: Int...) -> [SetValues] {
        reps.map { SetValues(pounds: pounds, reps: $0) }
    }

    /// The last time of `row`, in week `week` of this program.
    private static func last(
        _ sets: [SetValues], rpe: Int?, week: Int = 1, taken: Double? = nil, plannedSets: Int? = nil
    ) -> LastTime {
        LastTime(
            sets: Dictionary(uniqueKeysWithValues: sets.enumerated().map { ($0.offset + 1, $0.element) }),
            rpe: rpe,
            origin: LastTime.Origin(programID: "test", week: week, sessionID: "day"),
            taken: taken,
            plannedSets: plannedSets)
    }

    // MARK: Edit sets (plan 2026-12-03-edit-sets)

    /// A set removed in Edit sets is not a set missed: two of a planned three, the count two, all at their reps.
    @Test func aSetRemovedInEditSetsIsNotMissed() {
        let live = workout(["row": Self.sets(165, 8, 8)], ratings: ["row": 7], setCounts: ["row": 2])
        #expect(entry(live, "row")?.offer == Progression(direction: .stepUp, pounds: 170))
    }

    /// An added set counts as any other: four at their reps finish the exercise and offer the step up; one under
    /// its reps is a missed rep.
    @Test func aSetAddedInEditSetsCountsAsAnyOther() {
        let done = workout(["row": Self.sets(165, 8, 8, 8, 8)], ratings: ["row": 7], setCounts: ["row": 4])
        #expect(entry(done, "row")?.offer == Progression(direction: .stepUp, pounds: 170))
        let short = workout(["row": Self.sets(165, 8, 8, 8, 6)], ratings: ["row": 7], setCounts: ["row": 4])
        #expect(entry(short, "row")?.offer == nil)
    }

    /// Last time's count is what its sets are counted against: two done of two kept was not hard, so a hard day
    /// today does not drop.
    @Test func lastTimesSetsAreCountedAgainstItsOwnCount() {
        let last = Self.last(Self.sets(165, 8, 8), rpe: 9, plannedSets: 2)
        let live = workout(["row": Self.sets(165, 8, 7, 7)], ratings: ["row": 9], last: ["row": last])
        #expect(entry(live, "row")?.offer == nil)
        let missed = Self.last(Self.sets(165, 8, 8), rpe: 9)
        let dropped = workout(["row": Self.sets(165, 8, 7, 7)], ratings: ["row": 9], last: ["row": missed])
        #expect(entry(dropped, "row")?.offer?.direction == .stepDown)
    }

    /// A program's main lift set to Accessory keeps its program's work, planned from percentages with no RPE cap,
    /// so it is not asked (plan 2026-12-02-exercise-detail, NEEDS BEN 12).
    @Test func aMainLiftSetToAccessoryInEditExerciseKeepsItsProgramsWorkAndIsNotAsked() throws {
        let edited = ExerciseCatalog(
            programs: [Self.program],
            stored: StoredExercises(edited: ["squat": ExerciseFields(name: "Squat", liftType: .accessory)]))
        let program = try #require(edited.programs.first)
        let live = workout(["squat": Self.sets(240, 5, 5, 5)], ratings: ["squat": 7], program: program)
        #expect(entry(live, "squat")?.planned.rpeCap == nil)
        #expect(entry(live, "squat")?.offer == nil)
    }

    // MARK: Up

    @Test func anAccessorySetToMainLiftInEditExerciseIsNeverAsked() throws {
        let edited = ExerciseCatalog(
            programs: [Self.program],
            stored: StoredExercises(edited: ["row": ExerciseFields(name: "Row", liftType: .mainLift)]))
        let program = try #require(edited.programs.first)
        let live = workout(["row": Self.sets(165, 8, 8, 8)], ratings: ["row": 7], program: program)
        #expect(entry(live, "row")?.offer == nil)
    }

    @Test func everySetAtItsRepsAndRatedUnderTheCapOffersTheStepUp() {
        let live = workout(["row": Self.sets(165, 8, 8, 8)], ratings: ["row": 7])
        #expect(entry(live, "row")?.offer == Progression(direction: .stepUp, pounds: 170))
    }

    @Test func aRatingAtTheCapOffersNothing() {
        let live = workout(["row": Self.sets(165, 8, 8, 8)], ratings: ["row": 8])
        #expect(entry(live, "row")?.offer == nil)
    }

    @Test func aSetUnderItsRepsOffersNoStepUp() {
        let live = workout(["row": Self.sets(165, 8, 7, 8)], ratings: ["row": 6])
        #expect(entry(live, "row")?.offer == nil)
    }

    @Test func nothingIsOfferedBeforeItIsRated() {
        let live = workout(["row": Self.sets(165, 8, 8, 8)], ratings: [:])
        #expect(entry(live, "row")?.offer == nil)
    }

    @Test func nothingIsOfferedWhileASetIsNotLogged() {
        // Rated, then a set taken back: its rating stays stored.
        let live = workout(["row": Self.sets(165, 8, 8)], ratings: ["row": 6])
        #expect(entry(live, "row")?.offer == nil)
    }

    @Test func theStepIsAddedToTheHeaviestSet() {
        let live = workout(
            [
                "row": [
                    SetValues(pounds: 160, reps: 8), SetValues(pounds: 165, reps: 8), SetValues(pounds: 162.5, reps: 8),
                ]
            ],
            ratings: ["row": 7])
        #expect(entry(live, "row")?.offer?.pounds == 170)
    }

    // MARK: Who is asked

    @Test func aMainLiftIsNeverAsked() {
        let live = workout(["squat": Self.sets(240, 5, 5, 5)], ratings: ["squat": 6])
        #expect(entry(live, "squat")?.offer == nil)
    }

    @Test func workThatIsNoAccessoryIsNeverAsked() {
        let live = workout(["curl": Self.sets(30, 12, 12)], ratings: ["curl": 6])
        #expect(entry(live, "curl")?.offer == nil)
    }

    @Test func aBodyweightExerciseIsNeverAsked() {
        let live = workout(["dip": [SetValues(reps: 10), SetValues(reps: 10)]], ratings: ["dip": 6])
        #expect(entry(live, "dip")?.offer == nil)
    }

    @Test func aTimedSetIsNotAskedYet() {
        let live = workout(
            ["carry": [SetValues(pounds: 70, seconds: 30), SetValues(pounds: 70, seconds: 30)]], ratings: ["carry": 6])
        #expect(entry(live, "carry")?.offer == nil)
    }

    @Test func aDeloadIsNeverAsked() {
        let live = workout(week: 3, ["row": Self.sets(165, 8, 8)], ratings: ["row": 6])
        #expect(entry(live, "row")?.offer == nil)
    }

    // MARK: Down

    @Test func twoSessionsInARowWithMissedRepsOfferTheStepDown() {
        let last = Self.last(Self.sets(165, 8, 7, 6), rpe: 9)
        let live = workout(["row": Self.sets(165, 8, 7, 7)], ratings: ["row": 9], last: ["row": last])
        #expect(entry(live, "row")?.offer == Progression(direction: .stepDown, pounds: 160))
    }

    @Test func twoSessionsRatedTenOfferTheStepDown() {
        let last = Self.last(Self.sets(165, 8, 8, 8), rpe: 10)
        let live = workout(["row": Self.sets(165, 8, 8, 8)], ratings: ["row": 10], last: ["row": last])
        #expect(entry(live, "row")?.offer == Progression(direction: .stepDown, pounds: 160))
    }

    @Test func eitherWayOfBeingHardCountsForEachSession() {
        let last = Self.last(Self.sets(165, 8, 8, 8), rpe: 10)
        let live = workout(["row": Self.sets(165, 8, 6, 8)], ratings: ["row": 8], last: ["row": last])
        #expect(entry(live, "row")?.offer?.direction == .stepDown)
    }

    @Test func oneHardDayNeverDrops() {
        let last = Self.last(Self.sets(165, 8, 8, 8), rpe: 8)
        let live = workout(["row": Self.sets(165, 8, 6, 5)], ratings: ["row": 10], last: ["row": last])
        #expect(entry(live, "row")?.offer == nil)
    }

    @Test func aFirstTimeNeverDrops() {
        let live = workout(["row": Self.sets(165, 8, 6, 5)], ratings: ["row": 10])
        #expect(entry(live, "row")?.offer == nil)
    }

    @Test func aSetNotDoneLastTimeIsMissedReps() {
        let last = Self.last(Self.sets(165, 8, 8), rpe: 8)
        let live = workout(["row": Self.sets(165, 8, 6, 8)], ratings: ["row": 9], last: ["row": last])
        #expect(entry(live, "row")?.offer?.direction == .stepDown)
    }

    @Test func theLastTimeIsReadAgainstItsOwnWeeksTargets() {
        // Week 2 asks 10 reps: 8s then were missed reps, though week 1 asks 8.
        let last = Self.last(Self.sets(165, 8, 8, 8), rpe: 8, week: 2)
        let live = workout(["row": Self.sets(165, 8, 6, 8)], ratings: ["row": 9], last: ["row": last])
        #expect(entry(live, "row")?.offer?.direction == .stepDown)
    }

    @Test func aLastTimeInAProgramThisBuildDoesNotHaveIsNeverHard() {
        let gone = LastTime(
            sets: [1: SetValues(pounds: 165, reps: 1)],
            rpe: 10,
            origin: LastTime.Origin(programID: "gone", week: 1, sessionID: "day"),
            taken: nil
        )
        let live = workout(["row": Self.sets(165, 8, 6, 8)], ratings: ["row": 9], last: ["row": gone])
        #expect(entry(live, "row")?.offer == nil)
    }

    @Test func nothingUnderAStepIsOffered() {
        let last = Self.last(Self.sets(5, 8, 6, 6), rpe: 10)
        let live = workout(["row": Self.sets(5, 8, 6, 6)], ratings: ["row": 10], last: ["row": last])
        #expect(entry(live, "row")?.offer == nil)
    }

    // MARK: The answer

    @Test func theAnswerStoredIsTheEntrysOwn() {
        let answer = ProgressionAnswer(Progression(direction: .stepUp, pounds: 170), taken: true)
        let live = workout(["row": Self.sets(165, 8, 8, 8)], ratings: ["row": 7], answers: ["row": answer])
        #expect(entry(live, "row")?.answer == answer)
    }

    @Test func anAnswerToAnotherOfferIsNoAnswer() {
        // An offer of 170 answered, then the weight edited to 160: what is asked now is 165.
        let answer = ProgressionAnswer(Progression(direction: .stepUp, pounds: 170), taken: true)
        let live = workout(["row": Self.sets(160, 8, 8, 8)], ratings: ["row": 7], answers: ["row": answer])
        #expect(entry(live, "row")?.answer == nil)
        #expect(entry(live, "row")?.isAsking == true)
    }

    @Test func anOfferWithoutAnAnswerIsAsking() {
        let live = workout(["row": Self.sets(165, 8, 8, 8)], ratings: ["row": 7])
        #expect(entry(live, "row")?.isAsking == true)
    }

    // MARK: Next session

    @Test func theWeightTakenStartsEverySetNextSession() {
        let last = Self.last(Self.sets(165, 8, 8, 8), rpe: 7, taken: 170)
        let live = workout([:], ratings: [:], last: ["row": last])
        #expect(entry(live, "row")?.rows.map(\.values.pounds) == [170, 170, 170])
    }

    @Test func withNoWeightTakenTheLastTimesSetsStart() {
        let last = Self.last([SetValues(pounds: 160, reps: 8), SetValues(pounds: 165, reps: 8)], rpe: 7)
        let live = workout([:], ratings: [:], last: ["row": last])
        #expect(entry(live, "row")?.rows.map(\.values.pounds) == [160, 165, 165])
    }
}
