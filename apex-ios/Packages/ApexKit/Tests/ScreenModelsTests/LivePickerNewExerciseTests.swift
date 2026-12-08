import Core
import Foundation
import ScreenModels
import Store
import TestSupport
import Testing
import Training

/// A new exercise from inside Add exercise and Swap (Ben's pick C, 2026-12-04: "C, on no match, with the form";
/// `docs/decisions/2026-12-04-new-exercise-in-picker/`): when a search finds nothing, one row offers New exercise
/// with the typed name; it opens New exercise's form inside the picker's sheet, and ✓ makes it and picks it (Add) or
/// swaps it in (Swap). Against the real store in memory (`LiveFixture`: Upper Strength · Heavy Pull).
struct LivePickerNewExerciseTests {
    private let fixture: LiveFixture

    init() throws {
        fixture = try LiveFixture()
    }

    private func adding(_ storage: (any AppStorage)? = nil) throws -> LiveWorkoutModel {
        let (_, live) = try fixture.started(storage)
        live.openAdd()
        return live
    }

    private func typed(_ search: String, in live: LiveWorkoutModel) throws {
        var picker = try #require(live.picker)
        picker.search = search
        live.changePicker(picker)
    }

    private func form(typing search: String, in live: LiveWorkoutModel) throws -> NewExerciseModel {
        try typed(search, in: live)
        live.newExerciseTapped()
        return try #require(live.newExercise)
    }

    private func rows(_ live: LiveWorkoutModel) -> [ExercisePicker.Row] {
        (live.picker?.list ?? []).flatMap(\.rows)
    }

    private func stored(named name: String) throws -> Exercise.ID? {
        try fixture.store.exercises().added.first { $0.name == name }?.id
    }

    // MARK: - When the row shows (C: only while nothing matches)

    @Test func aSearchWithNoMatchOffersTheTypedName() throws {
        let live = try adding()
        try typed("  Landmine Press ", in: live)
        #expect(live.picker?.newExerciseName == "Landmine Press")
    }

    @Test func aSearchWithAMatchOffersNothing() throws {
        let live = try adding()
        try typed("Row", in: live)
        #expect(live.picker?.newExerciseName == nil)
    }

    /// One already in today's workout is a match too: it is listed, dimmed.
    @Test func aMatchAlreadyInTheWorkoutOffersNothing() throws {
        let live = try adding()
        try typed("Barbell Row", in: live)
        #expect(live.picker?.newExerciseName == nil)
    }

    @Test func anEmptySearchOffersNothing() throws {
        let live = try adding()
        try typed("   ", in: live)
        #expect(live.picker?.newExerciseName == nil)
        live.newExerciseTapped()
        #expect(live.newExercise == nil)
    }

    @Test func swapOffersItToo() throws {
        let (_, live) = try fixture.started()
        live.swapTapped("barbell-row")
        try typed("Landmine Press", in: live)
        #expect(live.picker?.newExerciseName == "Landmine Press")
    }

    /// Archived exercises are left out of the list, so an archived one's name offers the row; the form then asks.
    @Test func anArchivedNameOffersTheRow() throws {
        try fixture.store.archive("face-pulls", on: try #require(Day(iso: "2026-08-19")))
        let live = try adding()
        try typed("Face Pulls", in: live)
        #expect(live.picker?.newExerciseName == "Face Pulls")
    }

    // MARK: - The form

    @Test func theFormStartsWithTheTypedNameAndCanBeKeptAtOnce() throws {
        let live = try adding()
        let form = try form(typing: "Landmine Press ", in: live)
        #expect(form.draft.name == "Landmine Press")
        #expect(form.draft.canSave)
    }

    @Test func madeFromAddItIsPickedFirstAndTaggedNew() throws {
        let live = try adding()
        try form(typing: "Landmine Press", in: live).save()
        let id = try #require(try stored(named: "Landmine Press"))

        #expect(live.newExercise == nil)
        let picker = try #require(live.picker)
        #expect(picker.search.isEmpty)
        #expect(picker.picked == id)
        let first = try #require(rows(live).first)
        #expect(first.id == id && first.isNew && first.isPicked)
        #expect(first.line == "Never done, you fill in the first set")
        #expect(rows(live).filter(\.isNew).count == 1)
    }

    /// A never-done exercise arrives as any never-done add does: three sets to fill in, in a program's workout.
    @Test func madeThenPlacedItJoinsTheWorkout() throws {
        let live = try adding()
        try form(typing: "Landmine Press", in: live).save()
        let id = try #require(try stored(named: "Landmine Press"))
        live.addPicked(next: false)

        #expect(live.picker == nil)
        let entry = try #require(live.workout.exercises.last)
        #expect(entry.exercise.id == id)
        #expect(entry.rows.count == WorkoutChange.Plan.setsWhenNeverDone)
    }

    /// The filter and the order he chose stay; the one just made is listed even where the filter would hide it.
    @Test func theFilterStaysAndTheNewOneIsListedAnyway() throws {
        let live = try adding()
        var picker = try #require(live.picker)
        picker.filter = ExerciseFilter(bodyPart: .chest)
        picker.order = .mostDone
        live.changePicker(picker)
        try form(typing: "Landmine Press", in: live).save()

        #expect(live.picker?.filter == ExerciseFilter(bodyPart: .chest))
        #expect(live.picker?.order == .mostDone)
        #expect(rows(live).first?.isNew == true)
    }

    @Test func madeFromSwapItSwapsAtOnce() throws {
        let (_, live) = try fixture.started()
        live.swapTapped("barbell-row")
        try form(typing: "Landmine Press", in: live).save()
        let id = try #require(try stored(named: "Landmine Press"))

        #expect(live.picker == nil && live.newExercise == nil)
        #expect(live.workout.exercises[1].exercise.id == id)
        #expect(live.workout.exercises[1].replaced?.id == "barbell-row")
        #expect(live.openExercise == id)
    }

    /// The reason picked before the search is kept through the form: the list read again keeps it (review of #369).
    @Test func madeFromSwapItKeepsTheReasonPickedBefore() throws {
        let (_, live) = try fixture.started()
        live.swapTapped("barbell-row")
        var picker = try #require(live.picker)
        picker.pickReason(.noEquipment)
        live.changePicker(picker)
        try form(typing: "Landmine Press", in: live).save()

        #expect(live.workout.exercises[1].swapReason == .noEquipment)
        #expect(try fixture.store.openWorkout()?.changes.first?.reason == .noEquipment)
    }

    @Test func aMatchTappedPicksTheOneThatExists() throws {
        let live = try adding()
        let form = try form(typing: "Landmine Press", in: live)
        form.draft.name = "Lat Pull"
        form.openMatch("lat-pulldown")

        #expect(live.newExercise == nil)
        #expect(live.picker?.picked == "lat-pulldown")
        #expect(rows(live).allSatisfy { !$0.isNew })
        #expect(try fixture.store.exercises().added.isEmpty)
    }

    @Test func theDuplicateAlertsOpenPicksTheOneThatExists() throws {
        let live = try adding()
        let form = try form(typing: "Landmine Press", in: live)
        form.draft.name = "lat pulldown"
        form.save()
        let duplicate = try #require(form.duplicate)
        form.keepDuplicate(duplicate)

        #expect(live.newExercise == nil)
        #expect(live.picker?.picked == "lat-pulldown")
        #expect(try fixture.store.exercises().added.isEmpty)
    }

    @Test func anArchivedTwinUnarchivedIsPicked() throws {
        try fixture.store.archive("face-pulls", on: try #require(Day(iso: "2026-08-19")))
        let live = try adding()
        let form = try form(typing: "Face Pulls", in: live)
        form.save()
        let duplicate = try #require(form.duplicate)
        #expect(duplicate.isArchived)
        form.keepDuplicate(duplicate)

        #expect(live.newExercise == nil)
        #expect(live.picker?.picked == "face-pulls")
        #expect(rows(live).contains { $0.id == "face-pulls" })
        #expect(try fixture.store.exercises().archived["face-pulls"] == nil)
    }

    /// From Swap, a match already in the workout cannot stand in: nothing is swapped and the list stays.
    @Test func fromSwapAMatchInTheWorkoutSwapsNothing() throws {
        let (_, live) = try fixture.started()
        live.swapTapped("barbell-row")
        let form = try form(typing: "Landmine Press", in: live)
        form.openMatch("hammer-curl")

        #expect(live.picker != nil && live.newExercise == nil)
        #expect(live.workout.exercises[1].exercise.id == "barbell-row")
        // Swap lists nothing the workout holds, the match brought back included.
        #expect(!rows(live).contains { $0.id == "hammer-curl" })
    }

    /// An archived match tapped is brought back first: the list holds no archived exercise.
    @Test func anArchivedMatchTappedIsUnarchivedAndPicked() throws {
        try fixture.store.archive("face-pulls", on: try #require(Day(iso: "2026-08-19")))
        let live = try adding()
        try form(typing: "Face Pulls", in: live).openMatch("face-pulls")

        #expect(try fixture.store.exercises().archived["face-pulls"] == nil)
        #expect(live.picker?.picked == "face-pulls")
        #expect(rows(live).first?.id == "face-pulls")
    }

    @Test func fromSwapAnArchivedMatchIsUnarchivedThenSwappedIn() throws {
        try fixture.store.archive("face-pulls", on: try #require(Day(iso: "2026-08-19")))
        let (_, live) = try fixture.started()
        live.swapTapped("barbell-row")
        try form(typing: "Face Pulls", in: live).openMatch("face-pulls")

        #expect(try fixture.store.exercises().archived["face-pulls"] == nil)
        #expect(live.workout.exercises[1].exercise.id == "face-pulls")
    }

    /// One that exists, outside the filter, is listed first all the same, untagged.
    @Test func aMatchOutsideTheFilterIsListedFirst() throws {
        let live = try adding()
        var picker = try #require(live.picker)
        picker.filter = ExerciseFilter(bodyPart: .chest)
        live.changePicker(picker)
        try form(typing: "Landmine Press", in: live).openMatch("lat-pulldown")

        let first = try #require(rows(live).first)
        #expect(first.id == "lat-pulldown" && first.isPicked && !first.isNew)
    }

    /// One already in today's workout comes back first, dimmed, and nothing is picked.
    @Test func aMatchInTheWorkoutIsShownAndNotPicked() throws {
        let live = try adding()
        try form(typing: "Landmine Press", in: live).openMatch("barbell-row")

        #expect(live.picker?.picked == nil)
        let first = try #require(rows(live).first)
        #expect(first.id == "barbell-row" && first.isInWorkout)
    }

    /// The one just made passes the filter, never the search: a later search that finds nothing offers the row again.
    @Test func aLaterSearchStillOffersTheRow() throws {
        let live = try adding()
        try form(typing: "Landmine Press", in: live).save()
        try typed("Squat", in: live)
        #expect(!rows(live).contains { $0.isNew })
        try typed("Zercher Carry", in: live)
        #expect(live.picker?.newExerciseName == "Zercher Carry")
    }

    /// Made, but the list cannot be read again: the sheet closes rather than offer the name a second time.
    @Test func aReadThatFailsAfterTheWriteClosesTheSheet() throws {
        let failing = FailingStorage(fixture.store)
        let live = try adding(failing)
        let form = try form(typing: "Landmine Press", in: live)
        failing.failsReads = true
        form.save()

        #expect(live.picker == nil && live.newExercise == nil)
        #expect(live.failure != nil)
    }

    @Test func backKeepsTheSearchAndPicksNothing() throws {
        let live = try adding()
        _ = try form(typing: "Landmine Press", in: live)
        live.closeNewExercise()

        #expect(live.newExercise == nil)
        #expect(live.picker?.search == "Landmine Press")
        #expect(live.picker?.picked == nil)
        #expect(try stored(named: "Landmine Press") == nil)
    }

    @Test func closingTheSheetOnTheFormMakesNothing() throws {
        let live = try adding()
        _ = try form(typing: "Landmine Press", in: live)
        live.closePicker()

        #expect(live.picker == nil && live.newExercise == nil)
        #expect(try stored(named: "Landmine Press") == nil)
        live.openAdd()
        #expect(live.newExercise == nil)
    }

    @Test func aWriteThatFailsKeepsTheFormAndSaysSo() throws {
        let failing = FailingStorage(fixture.store)
        let live = try adding(failing)
        let form = try form(typing: "Landmine Press", in: live)
        failing.failsWrites = true
        form.save()

        #expect(form.failure != nil)
        #expect(live.newExercise === form)
        #expect(live.picker?.picked == nil)
    }

    /// The search field writes once more as the sheet leaves: after a swap made from the form, that write opens
    /// nothing.
    @Test func aLateChangeAfterTheSheetClosedOpensNothing() throws {
        let (_, live) = try fixture.started()
        live.swapTapped("barbell-row")
        let leaving = try #require(live.picker)
        try form(typing: "Landmine Press", in: live).save()
        live.changePicker(leaving)

        #expect(live.picker == nil && live.newExercise == nil)
    }
}
