import Core
import Foundation
import ScreenModels
import Store
import TestSupport
import Testing
import Training

/// PRs during the workout (APEX README, "Workout session, PRs"; workout-notes, "PRs during the workout"): the tag
/// beside the set that set the record from its tick, on the closed row too, gone when the set is unticked or edited
/// below the record; and Ben's haptic, success in place of the set's own tap.
struct LiveWorkoutRecordTests {
    private let fixture: LiveFixture

    init() throws {
        fixture = try LiveFixture()
    }

    /// Barbell Row last week at 160 × 8, four sets: today starts from it.
    private func startedAfterLastWeek() throws -> LiveWorkoutModel {
        let row = SetValues(pounds: 160, reps: 8)
        try fixture.lastWeek(["barbell-row": [1: row, 2: row, 3: row, 4: row]])
        return try fixture.started().1
    }

    /// Set 1 of Barbell Row raised to `pounds` in the set editor and ticked through its ✓.
    private func logHeavier(_ live: LiveWorkoutModel, _ pounds: Double, set number: Int = 1) throws {
        live.edit("barbell-row", set: number)
        var editor = try #require(live.editor)
        editor.weight = pounds
        live.editor = editor
        live.saveEdit()
        live.tick("barbell-row", set: number)
    }

    private func card(_ live: LiveWorkoutModel) throws -> ExerciseCard {
        try #require(live.cards.first { $0.card.id == "barbell-row" }?.card)
    }

    @Test func aHeavierSetIsTaggedAndPlaysSuccess() throws {
        let live = try startedAfterLastWeek()

        try logHeavier(live, 165)

        let card = try card(live)
        #expect(card.rows.map(\.isRecord) == [true, false, false, false])
        #expect(card.hasRecord)
        #expect(live.felt?.tap == WorkoutMoment.personalRecord.tap)
        #expect(live.workout.exercises.first { $0.exercise.id == "barbell-row" }?.record?.kind.name == "Est. 1RM PR")
    }

    @Test func theSameWeightAsLastTimeIsNoRecordAndPlaysTheSetsTap() throws {
        let live = try startedAfterLastWeek()

        live.tick("barbell-row", set: 1)

        #expect(try card(live).hasRecord == false)
        #expect(live.felt?.tap == WorkoutMoment.setLogged.tap)
    }

    @Test func untickingTheSetTakesTheTagAway() throws {
        let live = try startedAfterLastWeek()
        try logHeavier(live, 165)

        live.tick("barbell-row", set: 1)

        #expect(try card(live).hasRecord == false)
    }

    /// A later, heavier set takes the tag: one per exercise, the best est. 1RM.
    @Test func theTagMovesToTheBetterSet() throws {
        let live = try startedAfterLastWeek()
        try logHeavier(live, 165)
        try logHeavier(live, 170, set: 2)

        #expect(try card(live).rows.map(\.isRecord) == [false, true, false, false])
    }

    /// The first time an exercise is done there is nothing to beat (plan rule 4).
    @Test func aFirstTimeIsNeverTagged() throws {
        let (_, live) = try fixture.started()
        live.tick("plyo-push-up", set: 1)
        try logHeavier(live, 200)

        #expect(live.cards.allSatisfy { !$0.card.hasRecord })
    }

    /// PRs that would have been judged are never passed off as none.
    @Test func aFailedReadOfTheHistoryIsSaid() throws {
        let failing = FailingStorage(fixture.store)
        failing.failsLastTimesRead = true

        let (_, live) = try fixture.started(failing)

        #expect(live.failure != nil)
    }
}
