import Core
import Foundation
import Store
import Testing
import Training

/// What Home's check-in reads and writes: the latest finished workout of any run with its pain answer, and the
/// answer kept, changed in place, and gone with the workout.
struct WorkoutPainStoreTests {
    private static let zone = TimeZone(identifier: "Pacific/Honolulu") ?? .gmt
    private static let started = Date(timeIntervalSince1970: 1_787_234_400)  // 2026-08-20T14:00:00Z
    private static let day: TimeInterval = 86_400

    /// A run of Pillars started on Sunday 16 August.
    private func store(clock: SetClock? = nil) throws -> Store {
        let store = try clock.map { clock in try Store(.inMemory, now: { clock.now() }) } ?? Store(.inMemory)
        try store.startRun(of: "pillars", on: try #require(Day(iso: "2026-08-16")))
        return store
    }

    private func finish(_ sessionID: String, week: Int = 1, at start: Date, in store: Store) throws {
        try store.startWorkout(week: week, sessionID: sessionID, at: start, in: Self.zone)
        try store.finishWorkout(at: start.addingTimeInterval(32 * 60))
    }

    @Test func withNoFinishedWorkoutThereIsNothingToAsk() throws {
        let store = try store()
        #expect(try store.latestFinishedWorkout() == nil)
        try store.startWorkout(week: 1, sessionID: "upper", at: Self.started, in: Self.zone)
        #expect(try store.latestFinishedWorkout() == nil)
    }

    @Test func itIsTheLatestFinishedWorkoutByItsStart() throws {
        let store = try store()
        try finish("lower", at: Self.started.addingTimeInterval(Self.day), in: store)
        try finish("upper", at: Self.started, in: store)

        let check = try #require(try store.latestFinishedWorkout())
        #expect(check.workout.sessionID == "lower")
        #expect(check.workout.finishedAt == Self.started.addingTimeInterval(Self.day + 32 * 60))
        #expect(check.workout.zone == Self.zone)
        #expect(check.workout.id != nil)
        #expect(check.programID == "pillars")
        #expect(check.pain == nil)
    }

    /// Program-independent: a workout of a run that has ended is still the latest.
    @Test func itIsOfAnyRun() throws {
        let store = try store()
        try finish("upper", at: Self.started, in: store)
        try store.endRun(on: try #require(Day(iso: "2026-08-21")))
        #expect(try store.latestFinishedWorkout()?.workout.sessionID == "upper")
        try store.startRun(of: "summit", on: try #require(Day(iso: "2026-08-23")))
        #expect(try store.latestFinishedWorkout()?.programID == "pillars")
    }

    @Test func anAnswerIsKeptAndChangedInPlace() throws {
        let clock = SetClock(Self.started)
        let store = try store(clock: clock)
        try finish("upper", at: Self.started, in: store)
        let id = try #require(try store.latestFinishedWorkout()?.workout.id)

        try store.ratePain(4, ofWorkout: id, at: Self.started.addingTimeInterval(Self.day), in: Self.zone)
        #expect(try store.latestFinishedWorkout()?.pain == 4)
        clock.set(Self.started.addingTimeInterval(Self.day + 60))
        try store.ratePain(0, ofWorkout: id, at: Self.started.addingTimeInterval(Self.day + 60), in: Self.zone)
        #expect(try store.latestFinishedWorkout()?.pain == 0)
    }

    @Test func aWorkoutInProgressOrNoneIsNotRated() throws {
        let store = try store()
        try store.startWorkout(week: 1, sessionID: "upper", at: Self.started, in: Self.zone)
        let open = try #require(try store.openWorkout()?.id)
        #expect(throws: (any Error).self) { try store.ratePain(3, ofWorkout: open, at: Self.started, in: Self.zone) }
        #expect(throws: (any Error).self) {
            try store.ratePain(3, ofWorkout: UUID(), at: Self.started, in: Self.zone)
        }
    }

    @Test(arguments: [-1, 11])
    func aPainOutside0To10IsRefused(pain: Int) throws {
        let store = try store()
        try finish("upper", at: Self.started, in: store)
        let id = try #require(try store.latestFinishedWorkout()?.workout.id)
        #expect(throws: (any Error).self) { try store.ratePain(pain, ofWorkout: id, at: Self.started, in: Self.zone) }
        #expect(try store.latestFinishedWorkout()?.pain == nil)
    }

    @Test func deletingTheWorkoutRemovesItsAnswer() throws {
        let store = try store()
        try finish("upper", at: Self.started, in: store)
        let id = try #require(try store.latestFinishedWorkout()?.workout.id)
        try store.ratePain(6, ofWorkout: id, at: Self.started, in: Self.zone)

        try store.deleteWorkout(id)
        #expect(try store.latestFinishedWorkout() == nil)
        // Done again, the session's new workout has no answer of the old one's.
        try finish("upper", at: Self.started, in: store)
        #expect(try store.latestFinishedWorkout()?.pain == nil)
    }
}
