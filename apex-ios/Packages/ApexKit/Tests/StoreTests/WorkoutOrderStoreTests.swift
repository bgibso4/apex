import Core
import Foundation
import Store
import Testing
import Training

/// What Reorder's ✓ writes and reads: the order of the workout's slots, kept with the workout in progress, changed in
/// place, and gone with the workout.
struct WorkoutOrderStoreTests {
    private static let zone = TimeZone(identifier: "Pacific/Honolulu") ?? .gmt
    private static let started = Date(timeIntervalSince1970: 1_787_234_400)  // 2026-08-20T14:00:00Z

    /// A run of Pillars with a workout of week 1's upper session in progress, nothing logged.
    private func open() throws -> Store {
        let store = try Store(.inMemory)
        try store.startRun(of: "pillars", on: try #require(Day(iso: "2026-08-16")))
        try store.startWorkout(week: 1, sessionID: "upper", at: Self.started, in: Self.zone)
        return store
    }

    private func order(_ store: Store) throws -> [Exercise.ID] {
        try #require(try store.openWorkout()).order
    }

    @Test func aWorkoutWithNoOrderChosenHasNone() throws {
        #expect(try order(try open()).isEmpty)
    }

    @Test func theOrderIsKeptWithTheWorkout() throws {
        let store = try open()
        try store.reorder(["hammer-curl", "barbell-row", "bench-press"])
        #expect(try order(store) == ["hammer-curl", "barbell-row", "bench-press"])
    }

    @Test func keptAgainItChangesAndASlotItNoLongerNamesGoes() throws {
        let store = try open()
        try store.reorder(["hammer-curl", "barbell-row", "bench-press"])
        try store.reorder(["bench-press", "hammer-curl"])
        #expect(try order(store) == ["bench-press", "hammer-curl"])
    }

    @Test func discardTakesItWithTheWorkout() throws {
        let store = try open()
        try store.reorder(["hammer-curl", "barbell-row"])
        try store.discardWorkout()
        try store.startWorkout(week: 1, sessionID: "upper", at: Self.started, in: Self.zone)
        #expect(try order(store).isEmpty)
    }

    @Test func withNoWorkoutInProgressNothingIsKept() throws {
        let store = try Store(.inMemory)
        #expect(throws: StoreError.noWorkout) { try store.reorder(["barbell-row"]) }
    }
}
