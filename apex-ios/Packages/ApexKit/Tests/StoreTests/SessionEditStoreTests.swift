import Core
import Foundation
import GRDB
import Testing
import Training

@testable import Store

/// Edit session's one write (`SessionDetailStorage.saveWorkout`).
struct SessionEditStoreTests {
    private static let zone = TimeZone(identifier: "America/Chicago") ?? .gmt
    private static let start = Date(timeIntervalSince1970: 1_787_234_400)  // 2026-08-20T14:00:00Z

    private static func at(minutes: Double) -> Date { start.addingTimeInterval(minutes * 60) }

    private static func set(_ id: Exercise.ID, _ number: Int, _ pounds: Double, _ reps: Int, at minutes: Double)
        -> LoggedSet
    {
        let values = SetValues(pounds: pounds, reps: reps)
        return LoggedSet(exerciseID: id, number: number, values: values, loggedAt: at(minutes: minutes))
    }

    private func log(_ store: Store, _ set: LoggedSet) throws {
        let moment = try #require(set.loggedAt)
        try store.logSet(exerciseID: set.exerciseID, number: set.number, values: set.values, at: moment, in: Self.zone)
    }

    /// A finished upper session: two squat sets and a row set logged, the squat rated, one protocol ticked.
    private func finished(_ store: Store) throws -> UUID {
        let day = try #require(Day(iso: "2026-08-16"))
        try store.startRun(of: "pillars", on: day)
        try store.startWorkout(week: 1, sessionID: "upper", at: Self.start, in: Self.zone)
        try store.tick(ProtocolTick(.warmUp, "Hip Mobility Flow"), at: Self.at(minutes: 2), in: Self.zone)
        for number in 1...2 {
            try log(store, Self.set("back-squat", number, 225, 5, at: Double(10 * number)))
        }
        try log(store, Self.set("barbell-row", 1, 135, 8, at: 30))
        try store.rate(exerciseID: "back-squat", rpe: 8)
        let id = try #require(try store.openWorkout()?.id)
        try store.finishWorkout(at: Self.at(minutes: 60))
        return id
    }

    private func edit(of store: Store, _ id: UUID) throws -> SessionEdit {
        let workout = try #require(try store.finishedWorkout(id))
        return try #require(SessionEdit(workout.record))
    }

    @Test func itSavesTheTimesSetsRatingsAndTicks() throws {
        let store = try Store(.inMemory)
        let id = try finished(store)
        var edit = try edit(of: store, id)
        edit.startedAt = Self.at(minutes: -30)
        edit.finishedAt = Self.at(minutes: 90)
        edit.sets = [
            Self.set("back-squat", 1, 235, 5, at: 10),
            Self.set("back-squat", 2, 225, 4, at: 20),
            Self.set("back-squat", 3, 225, 4, at: 90),
        ]
        edit.ratings = ["back-squat": 9]
        edit.ticked = [ProtocolTick(.postWorkout, "Row")]

        try store.saveWorkout(id, edit)

        let record = try #require(try store.finishedWorkout(id)).record
        #expect(record.startedAt == Self.at(minutes: -30))
        #expect(record.finishedAt == Self.at(minutes: 90))
        #expect(record.sets == edit.sets)
        #expect(record.ratings == ["back-squat": 9])
        #expect(record.ticked == [ProtocolTick(.postWorkout, "Row")])
    }

    /// A kept set keeps the zone it was logged in; a set new to the workout is in the workout's zone.
    @Test func aSetAddedIsInTheWorkoutsZoneAndAKeptOneKeepsItsOwn() throws {
        let store = try Store(.inMemory)
        let id = try finished(store)
        try store.queue.write { database in
            try database.execute(sql: "UPDATE workout_set SET logged_zone = 'Pacific/Honolulu'")
        }
        var edit = try edit(of: store, id)
        edit.sets.append(
            Self.set("barbell-row", 2, 135, 8, at: 60))

        try store.saveWorkout(id, edit)

        let zones = try store.queue.read { database in
            try Row.fetchAll(
                database,
                sql: "SELECT exercise_id, set_number, logged_zone FROM workout_set ORDER BY exercise_id, set_number"
            ).map { "\($0["exercise_id"] as String) \($0["set_number"] as Int) \($0["logged_zone"] as String)" }
        }
        #expect(
            zones == [
                "back-squat 1 Pacific/Honolulu", "back-squat 2 Pacific/Honolulu", "barbell-row 1 Pacific/Honolulu",
                "barbell-row 2 America/Chicago",
            ])
    }

    @Test func anEndBeforeTheStartIsRefusedAndNothingIsWritten() throws {
        let store = try Store(.inMemory)
        let id = try finished(store)
        let before = try #require(try store.finishedWorkout(id))
        var edit = try edit(of: store, id)
        edit.sets = []
        edit.finishedAt = Self.at(minutes: -1)

        #expect(throws: (any Error).self) { try store.saveWorkout(id, edit) }
        #expect(try store.finishedWorkout(id) == before)
    }

    @Test func aWorkoutInProgressOrAnUnknownIdIsRefused() throws {
        let store = try Store(.inMemory)
        let id = try finished(store)
        let edit = try edit(of: store, id)
        try store.startWorkout(week: 2, sessionID: "upper", at: Self.at(minutes: 10_080), in: Self.zone)
        let open = try #require(try store.openWorkout()?.id)

        #expect(throws: (any Error).self) { try store.saveWorkout(open, edit) }
        #expect(throws: (any Error).self) { try store.saveWorkout(UUID(), edit) }
        #expect(try store.openWorkout()?.startedAt == Self.at(minutes: 10_080))
    }

    /// A set logged in edit takes the exercise's skip reason away; the progression answers stay (decision 6).
    @Test func aLoggedExerciseLosesItsSkipReasonAndAnswersStay() throws {
        let store = try Store(.inMemory)
        let day = try #require(Day(iso: "2026-08-16"))
        try store.startRun(of: "pillars", on: day)
        try store.startWorkout(week: 1, sessionID: "upper", at: Self.start, in: Self.zone)
        try store.skip(["barbell-row", "back-squat"], because: .ranOutOfTime)
        try log(store, Self.set("lat-pulldown", 1, 100, 10, at: 10))
        let answer = ProgressionAnswer(Progression(direction: .stepUp, pounds: 105), taken: true)
        try store.answer(exerciseID: "lat-pulldown", answer)
        let id = try #require(try store.openWorkout()?.id)
        try store.finishWorkout(at: Self.at(minutes: 60))
        var edit = try edit(of: store, id)
        edit.sets.append(
            Self.set("barbell-row", 1, 135, 8, at: 60))

        try store.saveWorkout(id, edit)

        let record = try #require(try store.finishedWorkout(id)).record
        #expect(record.skipReasons == ["back-squat": .ranOutOfTime])
        #expect(record.answers == ["lat-pulldown": answer])
    }

    @Test func itSavesTheWorkoutsNoteAndEachExercisesAndReadsThemBack() throws {
        let store = try Store(.inMemory)
        let id = try finished(store)
        var edit = try edit(of: store, id)
        #expect(edit.notes == WorkoutNotes())
        edit.notes[nil] = "Gym was busy."
        edit.notes["back-squat"] = "Belt on for all three."
        try store.saveWorkout(id, edit)

        let notes = try #require(try store.finishedWorkout(id)).record.notes
        #expect(notes == WorkoutNotes([nil: "Gym was busy.", "back-squat": "Belt on for all three."]))
    }

    @Test func aNoteIsChangedInPlaceAndOneEmptiedOrNotHeldGoes() throws {
        let clock = SetClock(Self.at(minutes: 100))
        let store = try Store(.inMemory, now: clock.now)
        let id = try finished(store)
        var edit = try edit(of: store, id)
        edit.notes = WorkoutNotes([nil: "Busy.", "back-squat": "Belt.", "barbell-row": "Straps."])
        try store.saveWorkout(id, edit)
        let made = try noteRows(store)

        clock.set(Self.at(minutes: 101))
        edit.notes[nil] = "Busy gym."
        edit.notes["back-squat"] = "  "
        edit.notes["barbell-row"] = "Straps."
        try store.saveWorkout(id, edit)
        edit.notes = WorkoutNotes([nil: "Busy gym."])
        try store.saveWorkout(id, edit)

        let rows = try noteRows(store)
        #expect(rows.map(\.text) == ["Busy gym."])
        #expect(rows.first?.id == made.first { $0.exercise == nil }?.id)
        #expect(rows.first?.createdAt == made.first?.createdAt)
        #expect(rows.first.map { $0.updatedAt > $0.createdAt } == true)
    }

    /// Every note emptied: none is held, and the delete keeps nothing (its `NOT IN` list is empty).
    @Test func emptyingEveryNoteRemovesThemAll() throws {
        let store = try Store(.inMemory)
        let id = try finished(store)
        var edit = try edit(of: store, id)
        edit.notes = WorkoutNotes([nil: "Busy.", "back-squat": "Belt."])
        try store.saveWorkout(id, edit)

        edit.notes[nil] = ""
        edit.notes["back-squat"] = " \n"
        try store.saveWorkout(id, edit)

        #expect(try noteRows(store).isEmpty)
        #expect(try #require(try store.finishedWorkout(id)).record.notes == WorkoutNotes())
    }

    @Test func deletingTheWorkoutRemovesItsNotes() throws {
        let store = try Store(.inMemory)
        let id = try finished(store)
        var edit = try edit(of: store, id)
        edit.notes = WorkoutNotes([nil: "Busy.", "back-squat": "Belt."])
        try store.saveWorkout(id, edit)

        try store.deleteWorkout(id)

        #expect(try noteRows(store).isEmpty)
    }

    private struct NoteRow {
        let id: String
        let exercise: String?
        let text: String
        let createdAt: String
        let updatedAt: String
    }

    private func noteRows(_ store: Store) throws -> [NoteRow] {
        try store.queue.read { database in
            try Row.fetchAll(
                database,
                sql: "SELECT id, exercise_id, text, created_at, updated_at FROM workout_note ORDER BY exercise_id"
            ).map {
                NoteRow(
                    id: $0["id"],
                    exercise: $0["exercise_id"],
                    text: $0["text"],
                    createdAt: $0["created_at"],
                    updatedAt: $0["updated_at"]
                )
            }
        }
    }
}
