import Core
import Foundation
import Store
import Testing
import Training

/// What Edit sets' ✓ writes (plan 2026-12-03-edit-sets): each exercise's new count, its removed sets gone, the sets
/// after a removed one moved down with all they hold, and each added set not logged with the numbers it copied, in
/// one transaction, kept with the workout in progress (migration `v23`, `workout_exercise.sets`).
struct EditSetsStoreTests {
    private static let zone = TimeZone(identifier: "Pacific/Honolulu") ?? .gmt
    private static let started = Date(timeIntervalSince1970: 1_787_234_400)  // 2026-08-20T14:00:00Z
    private static let row = "barbell-row"

    /// A run of Pillars with week 1's upper session in progress, nothing logged.
    private func open() throws -> Store {
        let store = try Store(.inMemory)
        try store.startRun(of: "pillars", on: try #require(Day(iso: "2026-08-16")))
        try store.startWorkout(week: 1, sessionID: "upper", at: Self.started, in: Self.zone)
        return store
    }

    private func record(_ store: Store) throws -> WorkoutRecord {
        try #require(try store.openWorkout())
    }

    private func sets(_ store: Store, of exerciseID: Exercise.ID = row) throws -> [LoggedSet] {
        try record(store).sets.filter { $0.exerciseID == exerciseID }
    }

    private func log(_ store: Store, _ number: Int, pounds: Double, reps: Int, minute: Double) throws {
        try store.logSet(
            exerciseID: Self.row,
            number: number,
            values: SetValues(pounds: pounds, reps: reps),
            at: Self.started.addingTimeInterval(minute * 60),
            in: Self.zone
        )
    }

    @Test func aWorkoutKeepsNoCountUntilOneIsEdited() throws {
        #expect(try record(try open()).setCounts.isEmpty)
    }

    @Test func theCountIsKeptWithTheWorkout() throws {
        let store = try open()
        try store.editSets([SetsEdit(exerciseID: Self.row, count: 5)])
        #expect(try record(store).setCounts == [Self.row: 5])
    }

    /// The count sits beside the exercise's RPE: neither takes the other away.
    @Test func theCountAndTheRPEKeepEachOther() throws {
        let store = try open()
        try store.rate(exerciseID: Self.row, rpe: 8)
        try store.editSets([SetsEdit(exerciseID: Self.row, count: 3)])
        try store.rate(exerciseID: Self.row, rpe: 9)
        #expect(try record(store).setCounts == [Self.row: 3])
        #expect(try record(store).ratings == [Self.row: 9])
    }

    /// An added set is a row not logged with the numbers it copied, after the sets there were.
    @Test func anAddedSetIsWrittenNotLogged() throws {
        let store = try open()
        try log(store, 1, pounds: 165, reps: 8, minute: 3)
        try store.editSets([
            SetsEdit(exerciseID: Self.row, count: 5, added: [SetValues(pounds: 165, reps: 8)])
        ])
        let fifth = try #require(try sets(store).first { $0.number == 5 })
        #expect(fifth.values == SetValues(pounds: 165, reps: 8))
        #expect(!fifth.isLogged)
    }

    /// The lead's care (c): removing set 3 moves a logged set 4 to set 3 with everything it holds: its numbers,
    /// its tick and the moment of it, the rest it skipped. Set 2, before it, is as it was.
    @Test func aLoggedSetAfterARemovedOneMovesDownWithAllItHolds() throws {
        let store = try open()
        try log(store, 2, pounds: 165, reps: 8, minute: 3)
        try store.saveSets(exerciseID: Self.row, [3: SetValues(pounds: 170, reps: 6)])
        try log(store, 4, pounds: 175, reps: 5, minute: 6)
        try store.skipRest()
        let before = try sets(store)
        let logged = try #require(before.first { $0.number == 4 })

        try store.editSets([SetsEdit(exerciseID: Self.row, count: 3, removed: [3])])

        let after = try sets(store)
        #expect(after.map(\.number) == [2, 3])
        #expect(after.first { $0.number == 2 } == before.first { $0.number == 2 })
        let moved = try #require(after.first { $0.number == 3 })
        #expect(moved.values == logged.values)
        #expect(moved.loggedAt == logged.loggedAt)
        #expect(moved.restSkipped)
    }

    /// Several removed at once: each row moves down by the count of removed sets before it.
    @Test func severalRemovedSetsCloseUpInOrder() throws {
        let store = try open()
        try store.saveSets(
            exerciseID: Self.row,
            [
                1: SetValues(pounds: 100, reps: 1), 2: SetValues(pounds: 100, reps: 2),
                3: SetValues(pounds: 100, reps: 3), 4: SetValues(pounds: 100, reps: 4),
                5: SetValues(pounds: 100, reps: 5),
            ])
        try store.editSets([SetsEdit(exerciseID: Self.row, count: 3, removed: [2, 4])])
        #expect(try sets(store).map(\.number) == [1, 2, 3])
        #expect(try sets(store).map(\.values.reps) == [1, 3, 5])
    }

    /// The timed set running moves down with its set.
    @Test func theSetRunningMovesDownWithItsSet() throws {
        let store = try open()
        try store.saveSets(exerciseID: "plank", [1: SetValues(seconds: 30)])
        try store.startTimer(
            exerciseID: "plank", number: 2, values: SetValues(seconds: 45), at: Self.started, in: Self.zone)
        try store.editSets([SetsEdit(exerciseID: "plank", count: 2, removed: [1])])
        #expect(try record(store).timer == WorkoutTimer(exerciseID: "plank", number: 1, startedAt: Self.started))
        #expect(try sets(store, of: "plank").map(\.values.seconds) == [45])
    }

    /// The lead's care (b): every exercise's change is one transaction; one that fails leaves all as they were.
    @Test func aChangeThatFailsLeavesEveryExerciseAsItWas() throws {
        let store = try open()
        try store.saveSets(exerciseID: Self.row, [3: SetValues(pounds: 170, reps: 6)])
        #expect(throws: (any Error).self) {
            try store.editSets([
                SetsEdit(exerciseID: Self.row, count: 3, removed: [3]),
                SetsEdit(exerciseID: "hammer-curl", count: 0),
            ])
        }
        #expect(try record(store).setCounts.isEmpty)
        #expect(try sets(store).map(\.number) == [3])
    }

    /// The sets changed, so the progression prompt asks again, as after a set logged (`forgetAnswer`). Another
    /// exercise's answer stays.
    @Test func editedSetsForgetTheExercisesAnswer() throws {
        let store = try open()
        let answer = ProgressionAnswer(Progression(direction: .stepUp, pounds: 170), taken: true)
        try store.answer(exerciseID: Self.row, answer)
        try store.answer(exerciseID: "overhead-press", answer)
        try store.editSets([SetsEdit(exerciseID: Self.row, count: 5, added: [SetValues(pounds: 165, reps: 8)])])
        #expect(try record(store).answers == ["overhead-press": answer])
    }

    /// Last time is judged against the count it kept: `LastTime.plannedSets` is the finished workout's column, and
    /// nil where it kept none.
    @Test func lastTimeCarriesTheCountItKept() throws {
        let store = try open()
        try log(store, 1, pounds: 165, reps: 8, minute: 3)
        try log(store, 2, pounds: 165, reps: 8, minute: 6)
        try store.editSets([SetsEdit(exerciseID: Self.row, count: 2, removed: [3, 4])])
        try store.saveSets(exerciseID: "overhead-press", [1: SetValues(pounds: 95, reps: 6)])
        try store.finishWorkout(at: Self.started.addingTimeInterval(3600))
        let last = try store.lastTimes(of: [Self.row, "overhead-press"])
        #expect(last[Self.row]?.plannedSets == 2)
        #expect(last["overhead-press"]?.plannedSets == nil)
    }

    @Test func withNoWorkoutInProgressNothingIsKept() throws {
        let store = try Store(.inMemory)
        #expect(throws: StoreError.noWorkout) { try store.editSets([SetsEdit(exerciseID: Self.row, count: 3)]) }
    }

    /// The count is read with the finished workout too: History, Session detail and last time plan with it.
    @Test func aFinishedWorkoutKeepsItsCount() throws {
        let store = try open()
        try store.editSets([SetsEdit(exerciseID: Self.row, count: 2)])
        try store.finishWorkout(at: Self.started.addingTimeInterval(3600))
        #expect(try store.history().runs.first?.workouts.first?.setCounts == [Self.row: 2])
        let id = try #require(try store.finishedWorkouts().first?.id)
        #expect(try store.finishedWorkout(id)?.record.setCounts == [Self.row: 2])
    }

    /// Session detail's ✓ rewrites a finished workout's sets and ratings; the count stays as it was, an unrated
    /// exercise's among them (the column's row is kept, its RPE emptied).
    @Test func sessionDetailsSaveKeepsTheCount() throws {
        let store = try open()
        try log(store, 1, pounds: 165, reps: 8, minute: 3)
        try store.rate(exerciseID: Self.row, rpe: 8)
        try store.editSets([SetsEdit(exerciseID: Self.row, count: 2), SetsEdit(exerciseID: "plank", count: 4)])
        try store.finishWorkout(at: Self.started.addingTimeInterval(3600))
        let id = try #require(try store.finishedWorkouts().first?.id)
        let finished = try #require(try store.finishedWorkout(id)?.record)

        try store.saveWorkout(id, try #require(SessionEdit(finished)))
        var edit = try #require(SessionEdit(finished))
        edit.ratings = [:]
        try store.saveWorkout(id, edit)

        let saved = try #require(try store.finishedWorkout(id)?.record)
        #expect(saved.setCounts == [Self.row: 2, "plank": 4])
        #expect(saved.ratings.isEmpty)
    }
}
