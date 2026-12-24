import Core
import Foundation
import ScreenModels
import Store
import TestSupport
import Testing
import Training

/// The card's Swap and ••• › Add exercise (plan 2026-12-02-live-card-actions, section 5): the picker is All
/// exercises' list without what the workout holds; Swap swaps on a tap and offers Undo swap; Add picks a row and
/// places it next or at the end. Against the real store in memory (`LiveFixture`: Upper Strength · Heavy Pull).
struct LiveWorkoutSwapTests {
    private let fixture: LiveFixture

    init() throws {
        fixture = try LiveFixture()
    }

    private func card(_ live: LiveWorkoutModel, _ id: Exercise.ID) -> ExerciseCard? {
        live.cards.first { $0.card.id == id }?.card
    }

    private func rowIDs(_ picker: ExercisePicker?) -> [Exercise.ID] {
        (picker?.list ?? []).flatMap(\.rows).map(\.id)
    }

    /// Ben, 2026-12-05: "Swap, the list under Suggested: Flat rows", as Add exercise's rows, without what the workout
    /// holds; 2026-12-07: "maybe not do recent and ... do alphabetical like we were": Add exercise's A to Z, a label
    /// per letter (its own order still opens on Recent).
    @Test func swapsListIsAddExercisesAToZWithoutWhatTheWorkoutHolds() throws {
        let (_, live) = try fixture.started()
        live.openAdd()
        #expect(live.picker?.order == .recent)
        live.picker?.order = .aToZ
        let expected = try #require(live.picker).list.compactMap { section in
            let ids = section.rows.filter { !$0.isInWorkout && $0.id != "barbell-row" }.map(\.id)
            return ids.isEmpty ? nil : [section.label] + ids
        }
        live.picker = nil
        live.swapTapped("barbell-row")
        #expect(live.picker?.list.map { [$0.label] + $0.rows.map(\.id) } == expected)
        #expect(live.picker?.list.allSatisfy { $0.note == nil } == true)
    }

    /// A lift never done reads "Never done" in Swap's list, as Add exercise words it (follow-up J1's default).
    @Test func swapsListSaysNeverDoneOfALiftNeverDone() throws {
        let (_, live) = try fixture.started()
        live.swapTapped("barbell-row")
        let row = try #require(live.picker?.list.flatMap(\.rows).first { $0.id == "lat-pulldown" })
        #expect(row.history == "Never done")
        #expect(row.line == "Cable")
    }

    @Test func swapIsOfferedUntilASetIsLogged() throws {
        let (_, live) = try fixture.started()
        #expect(card(live, "barbell-row")?.swap == "Swap")
        let row = try #require(live.workout.exercises.first { $0.exercise.id == "barbell-row" }?.rows.first)
        try fixture.store.logSet(
            exerciseID: "barbell-row", number: 1, values: row.values, at: fixture.clock.now, in: .gmt)
        #expect(card(live, "barbell-row")?.swap == nil)
    }

    @Test func thePickerLeavesOutWhatTheWorkoutHolds() throws {
        let (_, live) = try fixture.started()
        live.swapTapped("barbell-row")
        let ids = rowIDs(live.picker)
        #expect(ids.contains("lat-pulldown"))
        #expect(!ids.contains("barbell-row"))
        #expect(!ids.contains("hammer-curl"))
        #expect(live.picker?.title == "Swap for today")
        #expect(live.picker?.line == "Barbell Row stays in the program")
    }

    @Test func aTapSwapsAndUndoSwapBringsThePlannedOneBack() throws {
        let (_, live) = try fixture.started()
        live.swapTapped("barbell-row")
        live.pickRow("lat-pulldown")

        #expect(live.picker == nil)
        let ids = live.workout.exercises.map(\.exercise.id)
        #expect(ids.prefix(2) == ["weighted-pull-up", "lat-pulldown"])
        #expect(live.workout.exercises[1].replaced?.id == "barbell-row")
        #expect(card(live, "lat-pulldown")?.swap == "Undo swap")
        #expect(card(live, "lat-pulldown")?.standsFor == "for Barbell Row")
        #expect(live.openExercise == "lat-pulldown")

        live.swapTapped("lat-pulldown")
        #expect(live.workout.exercises[1].exercise.id == "barbell-row")
        #expect(live.openExercise == "barbell-row")
    }

    /// Swap's Add reason (the live demo's `swRsnItems`): a pick shows in the pill, picked again it is cleared.
    @Test func aReasonPickedThenPickedAgainIsCleared() throws {
        let (_, live) = try fixture.started()
        live.swapTapped("barbell-row")
        var picker = try #require(live.picker)
        #expect(picker.reason == nil)
        #expect(picker.reasonLabel == "Add reason")

        picker.pickReason(.machineBusy)
        #expect(picker.reason == .machineBusy)
        #expect(picker.reasonLabel == "Machine busy")
        picker.pickReason(.itHurts)
        #expect(picker.reason == .itHurts)
        picker.pickReason(.itHurts)
        #expect(picker.reason == nil)
        #expect(picker.reasonLabel == "Add reason")
    }

    /// The reason picked goes with the swap: the card reads "for Barbell Row · Machine busy", and so does Workout
    /// complete's Swapped.
    @Test func theReasonIsKeptWithTheSwapAndSaidWhereverItIs() throws {
        let (app, live) = try fixture.started()
        live.swapTapped("barbell-row")
        var picker = try #require(live.picker)
        picker.pickReason(.machineBusy)
        live.changePicker(picker)
        live.pickRow("lat-pulldown")

        #expect(card(live, "lat-pulldown")?.standsFor == "for Barbell Row · Machine busy")
        #expect(try fixture.store.openWorkout()?.changes.first?.reason == .machineBusy)
        try logAll(live, "lat-pulldown")
        live.finishAsItIs()
        let complete = try #require(app.workout.complete)
        #expect(
            complete.swapped == [
                WorkoutComplete.NameRow(name: "Lat Pulldown (Cable)", line: "for Barbell Row · Machine busy")
            ])
    }

    @Test func addPicksARowThenPlacesItNext() throws {
        let (_, live) = try fixture.started()
        live.openAdd()
        #expect(live.picker?.title == "Add exercise")
        live.pickRow("lat-pulldown")
        #expect(live.picker?.picked == "lat-pulldown")

        live.addPicked(next: true)

        #expect(live.picker == nil)
        let ids = live.workout.exercises.map(\.exercise.id)
        #expect(ids.prefix(2) == ["weighted-pull-up", "lat-pulldown"])
        #expect(live.workout.exercises[1].isAdded)
        #expect(live.workout.exercises[1].rows.count == 3)
        #expect(card(live, "lat-pulldown")?.lastLine == "Never done")
        // An added exercise offers Swap, which replaces it (falls out of Ben's pick for a workout without a program).
        #expect(card(live, "lat-pulldown")?.swap == "Swap")
        #expect(live.openExercise == "lat-pulldown")
    }

    @Test func addToEndPutsItLast() throws {
        let (_, live) = try fixture.started()
        live.openAdd()
        live.pickRow("lat-pulldown")
        live.addPicked(next: false)
        #expect(live.workout.exercises.last?.exercise.id == "lat-pulldown")
    }

    /// Add keeps its plan from last time with the exercise, so Home's resume card, read without last time, counts
    /// it done only after as many sets as the live screen plans.
    @Test func addKeepsThePlanFromLastTime() throws {
        try fixture.lastWeek([
            "lat-pulldown": [1: SetValues(pounds: 100, reps: 10), 2: SetValues(pounds: 100, reps: 9)]
        ])
        let (_, live) = try fixture.started()
        live.openAdd()
        live.pickRow("lat-pulldown")
        live.addPicked(next: false)
        let change = try #require(try fixture.store.openWorkout()?.changes.first)
        #expect(change.plan == WorkoutChange.Plan(sets: 2, kind: .reps, amount: 10))
        #expect(live.workout.exercises.last?.rows.count == 2)
    }

    @Test func aTappedRowTappedAgainIsLetGo() throws {
        let (_, live) = try fixture.started()
        live.openAdd()
        live.pickRow("lat-pulldown")
        live.pickRow("lat-pulldown")
        #expect(live.picker?.picked == nil)
    }

    /// A plan from a failed read of last time would be kept for good: nothing is added, the picker stays open.
    @Test func addWhoseLastTimeCannotBeReadAddsNothing() throws {
        let failing = FailingStorage(fixture.store)
        let (_, live) = try fixture.started(failing)
        live.openAdd()
        live.pickRow("lat-pulldown")
        failing.failsLastTimesRead = true
        live.addPicked(next: false)
        #expect(live.failure != nil)
        #expect(live.picker?.picked == "lat-pulldown")
        #expect(try fixture.store.openWorkout()?.changes.isEmpty == true)
    }

    @Test func aSwapThatFailsIsSaidAndChangesNothing() throws {
        let failing = FailingStorage(fixture.store)
        let (_, live) = try fixture.started(failing)
        live.swapTapped("barbell-row")
        failing.failsWrites = true
        live.pickRow("lat-pulldown")
        #expect(live.failure != nil)
        #expect(live.workout.exercises[1].exercise.id == "barbell-row")
    }

    /// Every set of `id` logged, straight to the store.
    private func logAll(_ live: LiveWorkoutModel, _ id: Exercise.ID) throws {
        let entry = try #require(live.workout.exercises.first { $0.exercise.id == id })
        for row in entry.rows {
            var values = row.values
            values.pounds = values.pounds ?? 100
            values.reps = values.reps ?? 10
            try fixture.store.logSet(
                exerciseID: id, number: row.number, values: values, at: fixture.clock.now, in: .gmt)
        }
    }

    @Test func workoutCompleteSaysWhatWasAddedAndSwapped() throws {
        let (app, live) = try fixture.started()
        live.swapTapped("barbell-row")
        live.pickRow("lat-pulldown")
        live.openAdd()
        live.pickRow("face-pulls")
        live.addPicked(next: false)
        try logAll(live, "face-pulls")

        live.finishAsItIs()

        let complete = try #require(app.workout.complete)
        #expect(complete.added == [WorkoutComplete.NameRow(name: "Face Pull", line: "3 sets")])
        #expect(complete.swapped == [WorkoutComplete.NameRow(name: "Lat Pulldown (Cable)", line: "for Barbell Row")])
    }

    @Test func theBinTakesAnAddedExerciseOutAtTheTick() throws {
        let (_, live) = try fixture.started()
        live.openAdd()
        live.pickRow("lat-pulldown")
        live.addPicked(next: false)
        live.openReorder()
        #expect(live.reorder?.remaining.last?.canBin == true)
        #expect(live.reorder?.remaining.first?.canBin == false)

        live.binRow("weighted-pull-up")
        live.binRow("lat-pulldown")
        #expect(live.workout.exercises.last?.exercise.id == "lat-pulldown")

        live.keepReorder()
        #expect(!live.workout.exercises.contains { $0.exercise.id == "lat-pulldown" })
        #expect(live.workout.exercises.first?.exercise.id == "weighted-pull-up")
    }

    /// Add exercise leaves the planned exercise swapped out of its list, and lists the one standing in for it as
    /// already in today's workout, which cannot be picked (issue 316's default).
    @Test func thePlannedExerciseStoodInForIsNeverOfferedAgain() throws {
        let (_, live) = try fixture.started()
        live.swapTapped("barbell-row")
        live.pickRow("lat-pulldown")
        live.openAdd()
        let rows = (live.picker?.list ?? []).flatMap(\.rows)
        #expect(!rows.contains { $0.id == "barbell-row" })
        #expect(rows.first { $0.id == "lat-pulldown" }?.isInWorkout == true)
        live.pickRow("barbell-row")
        live.pickRow("lat-pulldown")
        #expect(live.picker?.picked == nil)
    }

    @Test func theBinIsNotOfferedOnceASetOfItIsLogged() throws {
        let (_, live) = try fixture.started()
        live.openAdd()
        live.pickRow("face-pulls")
        live.addPicked(next: false)
        try fixture.store.logSet(
            exerciseID: "face-pulls",
            number: 1,
            values: SetValues(pounds: 30, reps: 12),
            at: fixture.clock.now,
            in: .gmt
        )
        live.openReorder()
        #expect(live.reorder?.remaining.last?.id == "face-pulls")
        #expect(live.reorder?.remaining.last?.canBin == false)
    }

    @Test func swapIsNotOfferedWhileASetOfItRuns() throws {
        let (_, live) = try fixture.started()
        #expect(card(live, "copenhagen-plank")?.swap == "Swap")
        try fixture.store.startTimer(
            exerciseID: "copenhagen-plank", number: 1, values: SetValues(seconds: 30), at: fixture.clock.now, in: .gmt)
        #expect(card(live, "copenhagen-plank")?.swap == nil)
    }

    /// A field writes once more as its sheet leaves (the Note sheet, Ben, 2026-12-03): the picker's search, written
    /// after the picker closed, opens nothing, and one from the other picker leaves the open one as it is.
    @Test func aChangeAfterThePickerClosedOpensNothing() throws {
        let (_, live) = try fixture.started()
        live.openAdd()
        var late = try #require(live.picker)
        late.search = "row"
        live.changePicker(late)
        #expect(live.picker?.search == "row")

        live.closePicker()
        live.changePicker(late)
        #expect(live.picker == nil)

        live.swapTapped("barbell-row")
        let open = live.picker
        live.changePicker(late)
        #expect(live.picker == open)
    }
}
