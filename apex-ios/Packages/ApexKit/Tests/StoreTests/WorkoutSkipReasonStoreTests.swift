import Core
import Foundation
import Store
import Testing
import Training

/// What the skip sheet writes and reads (issue 152, item 6): why Ben skipped an exercise, kept with the workout in
/// progress as he picks it, taken away when a set of the exercise is logged, and gone with the workout.
struct WorkoutSkipReasonStoreTests {
    private static let zone = TimeZone(identifier: "Pacific/Honolulu") ?? .gmt
    private static let started = Date(timeIntervalSince1970: 1_787_234_400)  // 2026-08-20T14:00:00Z
    private static let row = "barbell-row"
    private static let curl = "hammer-curl"

    /// A run of Pillars with a workout of week 1's upper session in progress, nothing logged.
    private func open() throws -> Store {
        let store = try Store(.inMemory)
        try store.startRun(of: "pillars", on: try #require(Day(iso: "2026-08-16")))
        try store.startWorkout(week: 1, sessionID: "upper", at: Self.started, in: Self.zone)
        return store
    }

    private func reasons(_ store: Store) throws -> [Exercise.ID: SkipReason] {
        try #require(try store.openWorkout()).skipReasons
    }

    @Test func aReasonIsKeptWithTheWorkout() throws {
        let store = try open()
        try store.skip([Self.row], because: .machineBusy)
        #expect(try reasons(store) == [Self.row: .machineBusy])
    }

    /// The demo's "Use Machine busy for the rest": several exercises in one write.
    @Test func severalExercisesTakeOneReasonAtOnce() throws {
        let store = try open()
        try store.skip([Self.row, Self.curl], because: .ranOutOfTime)
        #expect(try reasons(store) == [Self.row: .ranOutOfTime, Self.curl: .ranOutOfTime])
    }

    @Test func givenAgainItChangesInPlace() throws {
        let store = try open()
        try store.skip([Self.row], because: .machineBusy)
        try store.skip([Self.row], because: .itHurt)
        #expect(try reasons(store) == [Self.row: .itHurt])
    }

    /// The menu's chosen reason picked again clears it.
    @Test func nilTakesTheReasonAway() throws {
        let store = try open()
        try store.skip([Self.row, Self.curl], because: .noEquipment)
        try store.skip([Self.row], because: nil)
        #expect(try reasons(store) == [Self.curl: .noEquipment])
    }

    @Test func withNoWorkoutInProgressNothingIsKeptAndItThrows() throws {
        let store = try Store(.inMemory)
        try store.startRun(of: "pillars", on: try #require(Day(iso: "2026-08-16")))
        #expect(throws: StoreError.noWorkout) { try store.skip([Self.row], because: .itHurt) }
    }

    /// An exercise with a set logged is not skipped: its reason goes in the same write.
    @Test func loggingASetOfTheExerciseTakesItsReasonAway() throws {
        let store = try open()
        try store.skip([Self.row, Self.curl], because: .ranOutOfTime)
        try store.logSet(
            exerciseID: Self.row, number: 1, values: SetValues(pounds: 165, reps: 8), at: Self.started, in: Self.zone)
        #expect(try reasons(store) == [Self.curl: .ranOutOfTime])
    }

    /// The workout's own rows go with it: a reason left behind would refuse the workout's removal.
    @Test func discardingTheWorkoutRemovesItsReasons() throws {
        let store = try open()
        try store.skip([Self.row], because: .itHurt)
        try store.discardWorkout()
        #expect(try store.openWorkout() == nil)
    }

    @Test func deletingAFinishedWorkoutRemovesItsReasons() throws {
        let store = try open()
        try store.skip([Self.row], because: .itHurt)
        try store.finishWorkout(at: Self.started.addingTimeInterval(1800))
        try store.deleteWorkout(week: 1, sessionID: "upper")
        #expect(try store.finishedWorkouts().isEmpty)
    }
}
