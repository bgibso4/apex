import Core
import Foundation
import GRDB
import Store
import Testing
import Training

/// What Swap and Add exercise write and read: the exercises that stand in for planned ones and those added, kept
/// with the workout in progress, and gone with it.
struct WorkoutChangeStoreTests {
    private static let zone = TimeZone(identifier: "Pacific/Honolulu") ?? .gmt
    private static let started = Date(timeIntervalSince1970: 1_787_234_400)  // 2026-08-20T14:00:00Z

    /// A run of Pillars with a workout of week 1's upper session in progress, nothing logged.
    private func open() throws -> Store {
        let store = try Store(.inMemory)
        try store.startRun(of: "pillars", on: try #require(Day(iso: "2026-08-16")))
        try store.startWorkout(week: 1, sessionID: "upper", at: Self.started, in: Self.zone)
        return store
    }

    private func record(_ store: Store) throws -> WorkoutRecord { try #require(try store.openWorkout()) }

    /// An exercise never done, added: three sets of reps to fill in.
    private static let neverDone = WorkoutChange.Plan(last: nil)

    @Test func whatAddPlannedIsKeptWithItAndASwapKeepsNone() throws {
        let store = try open()
        let plan = WorkoutChange.Plan(sets: 4, kind: .seconds, amount: 30)
        try store.addToWorkout("copenhagen-plank", plan: plan, order: nil)
        try store.swap("barbell-row", for: "dumbbell-row")
        // Made in the same millisecond, so in no order between them.
        #expect(
            try record(store).changes.sorted { $0.exerciseID < $1.exerciseID } == [
                WorkoutChange(exerciseID: "copenhagen-plank", replaces: nil, plan: plan),
                WorkoutChange(exerciseID: "dumbbell-row", replaces: "barbell-row"),
            ])
    }

    @Test func aWorkoutWithNothingChangedHasNoChanges() throws {
        #expect(try record(try open()).changes.isEmpty)
    }

    @Test func aSwapIsKeptWithTheWorkout() throws {
        let store = try open()
        try store.swap("barbell-row", for: "dumbbell-row")
        #expect(try record(store).changes == [WorkoutChange(exerciseID: "dumbbell-row", replaces: "barbell-row")])
    }

    @Test func aSwapRenamesTheSlotItBeginsInTheOrder() throws {
        let store = try open()
        try store.reorder(["hammer-curl", "barbell-row", "bench-press"])
        try store.swap("barbell-row", for: "dumbbell-row")
        #expect(try record(store).order == ["hammer-curl", "dumbbell-row", "bench-press"])
        try store.undoSwap(of: "barbell-row")
        #expect(try record(store).order == ["hammer-curl", "barbell-row", "bench-press"])
    }

    /// Swap's reason, as Ben picked it on the sheet before the row (the live demo's `swapReason`), is kept with the
    /// swap; Undo swap takes it with the row.
    @Test func aSwapKeepsItsReasonAndUndoTakesItAway() throws {
        let store = try open()
        try store.swap("barbell-row", for: "dumbbell-row", because: .machineBusy)
        #expect(
            try record(store).changes == [
                WorkoutChange(exerciseID: "dumbbell-row", replaces: "barbell-row", reason: .machineBusy)
            ])
        try store.undoSwap(of: "barbell-row")
        try store.swap("barbell-row", for: "dumbbell-row")
        #expect(try record(store).changes == [WorkoutChange(exerciseID: "dumbbell-row", replaces: "barbell-row")])
    }

    /// The reason survives a relaunch: a store opened again on the same file reads it with the workout in progress,
    /// and with the workout once finished, as History's read gives it (Session detail and History read that).
    @Test func theReasonSurvivesARelaunchInProgressAndFinished() throws {
        let folder = TemporaryFolder()
        defer { folder.remove() }
        let swapped = WorkoutChange(exerciseID: "dumbbell-row", replaces: "barbell-row", reason: .itHurts)
        do {
            let store = try Store(.file(folder.database))
            try store.startRun(of: "pillars", on: try #require(Day(iso: "2026-08-16")))
            try store.startWorkout(week: 1, sessionID: "upper", at: Self.started, in: Self.zone)
            try store.swap("barbell-row", for: "dumbbell-row", because: .itHurts)
        }
        let relaunched = try Store(.file(folder.database))
        #expect(try record(relaunched).changes == [swapped])

        try relaunched.finishWorkout(at: Self.started.addingTimeInterval(3_600))
        let again = try Store(.file(folder.database))
        #expect(try again.history().workouts.first?.changes == [swapped])
    }

    /// A reason this build's menu does not have is said when read, never read as none.
    @Test func aReasonTheMenuDoesNotHaveIsSaid() throws {
        let folder = TemporaryFolder()
        defer { folder.remove() }
        let store = try Store(.file(folder.database))
        try store.startRun(of: "pillars", on: try #require(Day(iso: "2026-08-16")))
        try store.startWorkout(week: 1, sessionID: "upper", at: Self.started, in: Self.zone)
        try store.swap("barbell-row", for: "dumbbell-row", because: .machineBusy)
        try DatabaseQueue(path: folder.database.path).write { database in
            try database.execute(sql: "PRAGMA ignore_check_constraints = ON")
            try database.execute(sql: "UPDATE workout_change SET reason = 'too-crowded'")
        }

        #expect(throws: StoreError.notASwapReason("too-crowded")) { try store.openWorkout() }
    }

    @Test func undoSwapTakesItBack() throws {
        let store = try open()
        try store.swap("barbell-row", for: "dumbbell-row")
        try store.undoSwap(of: "barbell-row")
        #expect(try record(store).changes.isEmpty)
    }

    @Test func anExerciseIsInAWorkoutOnce() throws {
        let store = try open()
        try store.addToWorkout("lat-pulldown", plan: Self.neverDone, order: nil)
        #expect(throws: (any Error).self) { try store.addToWorkout("lat-pulldown", plan: Self.neverDone, order: nil) }
        #expect(throws: (any Error).self) { try store.swap("barbell-row", for: "lat-pulldown") }
    }

    @Test func theExerciseASwapStoodInForIsRefusedUntilTheSwapIsUndone() throws {
        let store = try open()
        try store.swap("barbell-row", for: "dumbbell-row")
        #expect(throws: StoreError.alreadyInWorkout("barbell-row")) {
            try store.addToWorkout("barbell-row", plan: Self.neverDone, order: nil)
        }
        #expect(throws: StoreError.alreadyInWorkout("barbell-row")) {
            try store.swap("hammer-curl", for: "barbell-row")
        }
        try store.undoSwap(of: "barbell-row")
        try store.swap("barbell-row", for: "dumbbell-row")
    }

    @Test func reorderTakesWhatTheBinTookInTheSameWrite() throws {
        let store = try open()
        try store.addToWorkout("lat-pulldown", plan: Self.neverDone, order: ["barbell-row", "lat-pulldown"])
        try store.swap("bench-press", for: "dumbbell-row")
        try store.reorder(["barbell-row"], removing: ["lat-pulldown", "dumbbell-row"])
        let record = try record(store)
        // The bin takes an added exercise only: a swap stays until Undo swap.
        #expect(record.changes == [WorkoutChange(exerciseID: "dumbbell-row", replaces: "bench-press")])
        #expect(record.order == ["barbell-row"])
    }

    @Test func anAddedExerciseIsKeptWithItsPlaceInOneWrite() throws {
        let store = try open()
        try store.addToWorkout(
            "lat-pulldown", plan: Self.neverDone, order: ["barbell-row", "lat-pulldown", "bench-press"])
        let record = try record(store)
        #expect(record.changes == [WorkoutChange(exerciseID: "lat-pulldown", replaces: nil, plan: Self.neverDone)])
        #expect(record.order == ["barbell-row", "lat-pulldown", "bench-press"])
    }

    @Test func anExerciseBenMadeComesWithItsChange() throws {
        let store = try open()
        let id = try store.add(ExerciseFields(name: "Sled Push", equipment: .other))
        try store.addToWorkout(id, plan: Self.neverDone, order: nil)
        let change = try #require(try record(store).changes.first)
        #expect(change.stored?.name == "Sled Push")
    }

    @Test func discardTakesThemWithTheWorkout() throws {
        let store = try open()
        try store.addToWorkout("lat-pulldown", plan: Self.neverDone, order: nil)
        try store.swap("barbell-row", for: "dumbbell-row")
        try store.discardWorkout()
        try store.startWorkout(week: 1, sessionID: "upper", at: Self.started, in: Self.zone)
        #expect(try record(store).changes.isEmpty)
    }

    @Test func withNoWorkoutInProgressNothingIsKept() throws {
        let store = try Store(.inMemory)
        #expect(throws: StoreError.noWorkout) {
            try store.addToWorkout("lat-pulldown", plan: Self.neverDone, order: nil)
        }
        #expect(throws: StoreError.noWorkout) { try store.swap("barbell-row", for: "dumbbell-row") }
    }
}
