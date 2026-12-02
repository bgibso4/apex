import Core
import Foundation
import GRDB
import Synchronization
import Testing
import Training

@testable import Store

/// The live workout's writes and reads (`WorkoutStorage`): each written as it happens, so a kill loses nothing.
struct WorkoutStoreTests {
    private static let honolulu = TimeZone(identifier: "Pacific/Honolulu") ?? .gmt
    private static let started = Date(timeIntervalSince1970: 1_787_234_400)  // 2026-08-20T14:00:00Z

    /// `minutes` after the workout started.
    private static func moment(_ minutes: Double) -> Date { started.addingTimeInterval(minutes * 60) }

    /// Logs set `number` of `exercise` at `minutes` after the start, in Honolulu.
    private func log(
        _ store: Store, _ exercise: String, _ number: Int, _ values: SetValues, at minutes: Double
    ) throws {
        try store.logSet(
            exerciseID: exercise,
            number: number,
            values: values,
            at: Self.moment(minutes),
            in: Self.honolulu
        )
    }

    /// A store on a run of Pillars that started on 2026-08-16, with session "upper" of week 1 in progress.
    private func started(_ store: Store) throws -> Store {
        try store.startRun(of: "pillars", on: try #require(Day(iso: "2026-08-16")))
        try store.startWorkout(week: 1, sessionID: "upper", at: Self.started, in: Self.honolulu)
        return store
    }

    @Test func noWorkoutIsInProgressAtFirst() throws {
        #expect(try Store(.inMemory).openWorkout() == nil)
    }

    @Test func startingWritesTheSessionTheMomentAndTheZone() throws {
        let store = try started(Store(.inMemory))

        let open = try #require(try store.openWorkout())

        #expect(open.id != nil)
        #expect(
            open
                == WorkoutRecord(week: 1, sessionID: "upper", startedAt: Self.started, zone: Self.honolulu, id: open.id)
        )
    }

    /// A start that writes nothing says so: it is never passed off as done.
    @Test func withNoRunNothingStartsAndItThrows() throws {
        let store = try Store(.inMemory)

        #expect(throws: (any Error).self) {
            try store.startWorkout(week: 1, sessionID: "upper", at: Self.started, in: Self.honolulu)
        }
        #expect(try store.openWorkout() == nil)
    }

    @Test func aSecondStartWhileOneIsInProgressChangesNothingAndThrows() throws {
        let store = try started(Store(.inMemory))

        #expect(throws: (any Error).self) {
            try store.startWorkout(week: 1, sessionID: "lower", at: Self.started, in: Self.honolulu)
        }
        #expect(try store.openWorkout()?.sessionID == "upper")
    }

    /// Ending the run finishes its workout in progress as it is, at its last set; the next run starts clean.
    @Test func endingTheRunFinishesItsWorkoutAtItsLastSet() throws {
        let store = try started(Store(.inMemory))
        try log(store, "row", 1, SetValues(reps: 8), at: 10)

        try store.endRun(on: try #require(Day(iso: "2026-08-21")))

        #expect(try store.openWorkout() == nil)
        try store.startRun(of: "pillars", on: try #require(Day(iso: "2026-08-23")))
        try store.startWorkout(week: 1, sessionID: "upper", at: Self.moment(60 * 72), in: Self.honolulu)
        #expect(try store.openWorkout()?.startedAt == Self.moment(60 * 72))
    }

    /// Starting the next program ends the run and so finishes its workout, as End program does.
    @Test func startingAnotherProgramFinishesTheWorkoutInProgress() throws {
        let store = try started(Store(.inMemory))

        try store.startRun(of: "pillars-hypertrophy", on: try #require(Day(iso: "2026-08-21")))

        #expect(try store.openWorkout() == nil)
        try store.startWorkout(week: 1, sessionID: "upper", at: Self.moment(60 * 24), in: Self.honolulu)
        #expect(try store.openWorkout()?.sessionID == "upper")
    }

    @Test func aSetIsLoggedUnloggedAndKeepsItsNumbers() throws {
        let store = try started(Store(.inMemory))
        let logged = Self.moment(10)
        let values = SetValues(pounds: 162.5, reps: 8)

        try log(store, "barbell-row", 1, values, at: 10)
        #expect(
            try store.openWorkout()?.sets == [
                LoggedSet(exerciseID: "barbell-row", number: 1, values: values, loggedAt: logged)
            ])

        try store.unlogSet(exerciseID: "barbell-row", number: 1)
        #expect(
            try store.openWorkout()?.sets == [
                LoggedSet(exerciseID: "barbell-row", number: 1, values: values, loggedAt: nil)
            ])
    }

    @Test func aSavedSetKeepsItsNumbersAndWhetherItIsLogged() throws {
        let store = try started(Store(.inMemory))
        let logged = Self.moment(10)
        try store.saveSets(exerciseID: "barbell-row", [2: SetValues(pounds: 63)])
        try log(store, "barbell-row", 1, SetValues(pounds: 60, reps: 8), at: 10)
        try store.saveSets(exerciseID: "barbell-row", [1: SetValues(pounds: 65, reps: 8)])

        let sets = try #require(try store.openWorkout()?.sets)
        #expect(sets.map(\.number) == [1, 2])
        #expect(
            sets[0]
                == LoggedSet(
                    exerciseID: "barbell-row", number: 1, values: SetValues(pounds: 65, reps: 8), loggedAt: logged))
        #expect(
            sets[1] == LoggedSet(exerciseID: "barbell-row", number: 2, values: SetValues(pounds: 63), loggedAt: nil))
    }

    @Test func skippingTheRestMarksTheSetLoggedLast() throws {
        let store = try started(Store(.inMemory))
        try log(store, "row", 1, SetValues(reps: 8), at: 10)
        try log(store, "row", 2, SetValues(reps: 8), at: 14)

        try store.skipRest()

        #expect(try store.openWorkout()?.sets.map(\.restSkipped) == [false, true])
    }

    @Test func aProtocolIsTickedAndUnticked() throws {
        let store = try started(Store(.inMemory))
        let rope = ProtocolTick(.warmUp, "Jump Rope")

        try store.tick(rope, at: Self.started, in: Self.honolulu)
        try store.tick(rope, at: Self.started, in: Self.honolulu)
        #expect(try store.openWorkout()?.ticked == [rope])

        try store.untick(rope)
        #expect(try store.openWorkout()?.ticked == [])
    }

    @Test func finishingEndsItAndListsItAsDone() throws {
        let store = try started(Store(.inMemory))
        let finished = Self.moment(60)

        try store.finishWorkout(at: finished)

        #expect(try store.openWorkout() == nil)
        let done = try #require(try store.finishedWorkouts().first)
        #expect(done.finishedAt == finished)
        #expect(done.sessionID == "upper")
        #expect(done.day == Day(iso: "2026-08-20"))
    }

    /// A phone whose clock went back never finishes a workout before it started.
    @Test func aWorkoutNeverFinishesBeforeItStarted() throws {
        let store = try started(Store(.inMemory))

        try store.finishWorkout(at: Self.moment(-60))

        #expect(try store.finishedWorkouts().first?.finishedAt == Self.started)
    }

    /// 9A: the day a workout counts for is its start's date where he was. 11:40 pm in Honolulu is already the
    /// next day in UTC.
    @Test func theDayIsTheStartsDateWhereHeWas() throws {
        let store = try Store(.inMemory)
        try store.startRun(of: "pillars", on: try #require(Day(iso: "2026-08-16")))
        let late = Self.moment(19 * 60 + 40)  // 11:40 pm in Honolulu, 09:40 the next day in UTC
        try store.startWorkout(week: 1, sessionID: "upper", at: late, in: Self.honolulu)

        #expect(try store.openWorkout()?.day == Day(iso: "2026-08-20"))
    }

    @Test func discardingRemovesItAndAllItHolds() throws {
        let store = try started(Store(.inMemory))
        try log(store, "row", 1, SetValues(reps: 8), at: 0)
        try store.tick(ProtocolTick(.warmUp, "Jump Rope"), at: Self.started, in: Self.honolulu)

        try store.discardWorkout()

        #expect(try store.openWorkout() == nil)
        #expect(try store.finishedWorkouts().isEmpty)
        // The session can be started again.
        try store.startWorkout(week: 1, sessionID: "upper", at: Self.started, in: Self.honolulu)
        #expect(try store.openWorkout()?.sets == [])
    }

    /// Delete workout on the done card (Ben, 2026-12-01): the finished workout of that session and week goes, with
    /// every row of its own; another finished workout and the one in progress stay; the session can be done again.
    @Test func deletingAFinishedWorkoutRemovesItAndAllItHoldsAlone() throws {
        let store = try started(Store(.inMemory))
        try log(store, "row", 1, SetValues(reps: 8), at: 0)
        try store.tick(ProtocolTick(.warmUp, "Jump Rope"), at: Self.started, in: Self.honolulu)
        try store.rate(exerciseID: "row", rpe: 8)
        try store.finishWorkout(at: Self.moment(30))
        try store.startWorkout(week: 1, sessionID: "lower", at: Self.moment(60), in: Self.honolulu)
        try log(store, "row", 1, SetValues(reps: 6), at: 61)
        try store.finishWorkout(at: Self.moment(90))
        try store.startWorkout(week: 2, sessionID: "upper", at: Self.moment(120), in: Self.honolulu)

        try store.deleteWorkout(week: 1, sessionID: "upper")

        #expect(try store.finishedWorkouts().map(\.sessionID) == ["lower"])
        #expect(try store.openWorkout()?.week == 2)
        #expect(try store.lastTimes(of: ["row"])["row"]?.inOrder.map(\.reps) == [6])
        // Its set, its tick and its rating are gone; the other workout's set stays.
        #expect(try rows(in: "workout_set", of: store) == 1)
        #expect(try rows(in: "workout_protocol", of: store) == 0)
        #expect(try rows(in: "workout_exercise", of: store) == 0)
    }

    /// Only the run the app is on: the same session of the same week, done in a run that ended, stays.
    @Test func deletingLeavesAnEndedRunsWorkout() throws {
        let store = try started(Store(.inMemory))
        try log(store, "row", 1, SetValues(reps: 8), at: 0)
        try store.finishWorkout(at: Self.moment(30))
        try store.startRun(of: "pillars", on: try #require(Day(iso: "2026-08-21")))
        try store.startWorkout(week: 1, sessionID: "upper", at: Self.moment(1440), in: Self.honolulu)
        try store.finishWorkout(at: Self.moment(1470))

        try store.deleteWorkout(week: 1, sessionID: "upper")

        #expect(try store.finishedWorkouts().isEmpty)
        #expect(try rows(in: "workout", of: store) == 1)
        #expect(try store.lastTimes(of: ["row"])["row"]?.inOrder.map(\.reps) == [8])
    }

    /// How many rows `table` holds, read past the store's own statements.
    private func rows(in table: String, of store: Store) throws -> Int? {
        try store.queue.read { try Int.fetchOne($0, sql: "SELECT COUNT(*) FROM \(table)") }
    }

    /// The one in progress is Discard's, never Delete's.
    @Test func deletingLeavesTheWorkoutInProgress() throws {
        let store = try started(Store(.inMemory))

        try store.deleteWorkout(week: 1, sessionID: "upper")

        #expect(try store.openWorkout()?.sessionID == "upper")
    }

    @Test func aFinishedSessionCannotBeStartedAgain() throws {
        let store = try started(Store(.inMemory))
        try store.finishWorkout(at: Self.started)

        #expect(throws: (any Error).self) {
            try store.startWorkout(week: 1, sessionID: "upper", at: Self.started, in: Self.honolulu)
        }
    }

    /// Only the run the app is on: a workout of an ended run is not listed.
    @Test func finishedWorkoutsAreTheRunsOwn() throws {
        let store = try started(Store(.inMemory))
        try store.finishWorkout(at: Self.started)
        try store.startRun(of: "pillars", on: try #require(Day(iso: "2026-08-23")))

        #expect(try store.finishedWorkouts().isEmpty)
    }

    /// Everything is written as it happens: closing the file loses nothing (decision 4B).
    @Test func aWorkoutSurvivesClosingTheFile() throws {
        let folder = TemporaryFolder()
        defer { folder.remove() }
        let logged = Self.moment(10)
        do {
            let store = try started(Store(.file(folder.database)))
            try log(store, "row", 1, SetValues(pounds: 63, reps: 8), at: 10)
        }

        let reopened = try Store(.file(folder.database))
        #expect(
            try reopened.openWorkout()?.sets == [
                LoggedSet(exerciseID: "row", number: 1, values: SetValues(pounds: 63, reps: 8), loggedAt: logged)
            ])
    }

    @Test func everyWriteRingsTheBell() throws {
        let bell = StorageBell()
        let rings = Rings()
        bell.listen { rings.add() }
        let store = try Store(.inMemory, bell: bell)

        _ = try started(store)
        try store.skipRest()

        #expect(rings.count == 3)
    }
}

/// How many times a bell rang.
private final class Rings: Sendable {
    private let rung = Mutex(0)

    var count: Int { rung.withLock { $0 } }

    func add() { rung.withLock { $0 += 1 } }
}
