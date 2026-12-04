import Core
import Foundation
import Store
import Testing
import Training

/// What the progression prompt writes and reads (plan 2026-12-01-workout-finishing, 6c): Ben's answer, kept with
/// the workout in progress, taken away by any change to the exercise's sets or rating, and read with the last
/// time as the weight next session starts from.
struct WorkoutProgressionStoreTests {
    private static let zone = TimeZone(identifier: "Pacific/Honolulu") ?? .gmt
    private static let started = Date(timeIntervalSince1970: 1_787_234_400)  // 2026-08-20T14:00:00Z
    private static let offer = Progression(direction: .stepUp, pounds: 170)
    private static let row = "barbell-row"

    private static func moment(_ minutes: Double) -> Date { started.addingTimeInterval(minutes * 60) }

    /// A run of Pillars with a workout of week 1's upper session in progress, Barbell Row's three sets logged.
    private func open() throws -> Store {
        let store = try Store(.inMemory)
        try store.startRun(of: "pillars", on: try #require(Day(iso: "2026-08-16")))
        try store.startWorkout(week: 1, sessionID: "upper", at: Self.started, in: Self.zone)
        for number in 1...3 {
            try store.logSet(
                exerciseID: Self.row,
                number: number,
                values: SetValues(pounds: 165, reps: 8),
                at: Self.moment(Double(number)),
                in: Self.zone
            )
        }
        try store.rate(exerciseID: Self.row, rpe: 7)
        return store
    }

    private func answers(_ store: Store) throws -> [Exercise.ID: ProgressionAnswer] {
        try #require(try store.openWorkout()).answers
    }

    @Test func anAnswerIsKeptWithTheWorkout() throws {
        let store = try open()
        try store.answer(exerciseID: Self.row, ProgressionAnswer(Self.offer, taken: true))
        #expect(try answers(store) == [Self.row: ProgressionAnswer(Self.offer, taken: true)])
    }

    @Test func answeredAgainItChangesInPlace() throws {
        let store = try open()
        try store.answer(exerciseID: Self.row, ProgressionAnswer(Self.offer, taken: true))
        let down = Progression(direction: .stepDown, pounds: 160)
        try store.answer(exerciseID: Self.row, ProgressionAnswer(down, taken: false))
        #expect(try answers(store) == [Self.row: ProgressionAnswer(down, taken: false)])
    }

    @Test func undoTakesTheAnswerAway() throws {
        let store = try open()
        try store.answer(exerciseID: Self.row, ProgressionAnswer(Self.offer, taken: true))
        try store.answer(exerciseID: Self.row, nil)
        #expect(try answers(store).isEmpty)
    }

    @Test func withNoWorkoutInProgressNothingIsAnsweredAndItThrows() throws {
        let store = try Store(.inMemory)
        try store.startRun(of: "pillars", on: try #require(Day(iso: "2026-08-16")))
        #expect(throws: StoreError.noWorkout) {
            try store.answer(exerciseID: Self.row, ProgressionAnswer(Self.offer, taken: true))
        }
    }

    /// workout-notes: "If a set is edited or un-logged after the prompt was answered, work the answer out again."
    @Test(arguments: ["save", "unlog", "log", "rate"])
    func aChangeToTheExercisesSetsOrRatingTakesItsAnswerAway(change: String) throws {
        let store = try open()
        try store.answer(exerciseID: Self.row, ProgressionAnswer(Self.offer, taken: true))
        try store.answer(exerciseID: "hammer-curl", ProgressionAnswer(Self.offer, taken: false))
        switch change {
        case "save": try store.saveSets(exerciseID: Self.row, [2: SetValues(pounds: 160, reps: 8)])
        case "unlog": try store.unlogSet(exerciseID: Self.row, number: 3)
        case "log":
            try store.logSet(
                exerciseID: Self.row,
                number: 4,
                values: SetValues(pounds: 165, reps: 8),
                at: Self.moment(5),
                in: Self.zone
            )
        default: try store.rate(exerciseID: Self.row, rpe: 8)
        }
        #expect(try answers(store) == ["hammer-curl": ProgressionAnswer(Self.offer, taken: false)])
    }

    @Test func discardingTheWorkoutRemovesItsAnswers() throws {
        let store = try open()
        try store.answer(exerciseID: Self.row, ProgressionAnswer(Self.offer, taken: true))
        try store.discardWorkout()
        try store.startWorkout(week: 1, sessionID: "upper", at: Self.moment(60), in: Self.zone)
        #expect(try answers(store).isEmpty)
    }

    @Test func deletingAFinishedWorkoutRemovesItsAnswers() throws {
        let store = try open()
        try store.answer(exerciseID: Self.row, ProgressionAnswer(Self.offer, taken: true))
        try store.finishWorkout(at: Self.moment(30))
        try store.deleteFinished("upper")
        #expect(try store.lastTimes(of: [Self.row])[Self.row] == nil)
    }

    @Test func theLastTimeSaysWhereItWasDoneAndTheWeightTaken() throws {
        let store = try open()
        try store.answer(exerciseID: Self.row, ProgressionAnswer(Self.offer, taken: true))
        try store.finishWorkout(at: Self.moment(30))

        let last = try #require(try store.lastTimes(of: [Self.row])[Self.row])
        #expect(last.origin == LastTime.Origin(programID: "pillars", week: 1, sessionID: "upper"))
        #expect(last.taken == .pounds(170))
    }

    /// A timed set's answer is a set time, kept in seconds (plan 2026-12-03-timed-progression).
    @Test func aTimedAnswerIsStoredAndReadInSeconds() throws {
        let store = try open()
        let offer = Progression(direction: .stepUp, target: .seconds(60))
        try store.answer(exerciseID: Self.row, ProgressionAnswer(offer, taken: true))
        #expect(try answers(store) == [Self.row: ProgressionAnswer(offer, taken: true)])
        try store.finishWorkout(at: Self.moment(30))
        #expect(try store.lastTimes(of: [Self.row])[Self.row]?.taken == .seconds(60))
    }

    @Test func aWeightNotTakenIsNoWeightTaken() throws {
        let store = try open()
        try store.answer(exerciseID: Self.row, ProgressionAnswer(Self.offer, taken: false))
        try store.finishWorkout(at: Self.moment(30))
        #expect(try store.lastTimes(of: [Self.row])[Self.row]?.taken == nil)
    }
}
