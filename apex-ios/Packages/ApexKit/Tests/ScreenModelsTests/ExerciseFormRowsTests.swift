import Core
import Foundation
import ScreenModels
import Store
import TestSupport
import Testing
import Training

/// New exercise's and Edit exercise's Counted by and Weight rows, and the Progression step that follows them (the
/// catalogue page, 2026-12-22, build plan step 3; the exercise form page, 2026-12-23, A: "the rows are fine as
/// drawn"). The run is the sample Pillars from Monday 2026-08-03, seen on Thursday 2026-08-20.
struct ExerciseFormRowsTests: ProgressTesting {
    let fixture: LiveFixture

    init() throws {
        fixture = try LiveFixture()
        try fixture.store.startRun(of: "pillars", on: day("2026-08-03"))
    }

    private func newForm() throws -> NewExerciseModel {
        let list = home().programs.allExercises()
        list.openNewExercise()
        return try #require(list.newExercise)
    }

    private func editing(_ exercise: Exercise) throws -> (ExerciseDetailModel, EditExerciseModel) {
        let detail = home().programs.exerciseDetail(of: exercise)
        detail.openEdit()
        return (detail, try #require(detail.editing))
    }

    // MARK: - New exercise

    @Test func aNewExerciseStartsAsRepsWithTheWholeLoad() throws {
        let draft = try newForm().draft
        #expect(draft.counting == .reps && draft.weight == .whole)
        #expect(draft.countingLine == ExerciseFormLine("A set row reads SET · WEIGHT · REPS."))
        #expect(draft.weightLine == ExerciseFormLine("The weight you lift: bar, dumbbell or stack."))
        #expect(draft.steps.map(\.title) == ["2.5 lb", "5 lb", "10 lb"])
        #expect(draft.stepLine == "What “Felt easy” adds and “Felt hard” takes off.")
    }

    /// The catalogue page: "Choosing Bodyweight still sets Weight to None for you, as today; you can change it."
    @Test func bodyweightTakesTheWeightAwayAndTheStepWithIt() throws {
        let draft = try newForm().draft
        draft.equipment = .bodyweight
        #expect(draft.weight == Exercise.Weight.none)
        #expect(draft.weightLine == ExerciseFormLine("No weight column."))
        #expect(draft.steps.isEmpty && draft.noStep == "none for reps")
        draft.weight = .added
        #expect(draft.weightLine == ExerciseFormLine("Your body plus what you add, shown “+25 lb”."))
        #expect(draft.countingLine == ExerciseFormLine("A set row reads SET · ADDED · REPS."))
    }

    /// Time is in seconds, with or without a weight (the timed progression steps the time: plan
    /// 2026-12-03-timed-progression); the step goes back to its first when its kind changes.
    @Test func timeStepsInSecondsAndAChangeOfKindResetsTheStep() throws {
        let draft = try newForm().draft
        draft.progressionStep = 10
        draft.counting = .time
        #expect(draft.countedBy == .time(clock: .hold))
        #expect(draft.steps.map(\.title) == ["5 sec", "10 sec", "15 sec"] && draft.progressionStep == 5)
        #expect(draft.stepLine == "What “Felt easy” adds to the time and “Felt hard” takes off.")
        #expect(draft.countingLine == ExerciseFormLine("A set row reads SET · WEIGHT · TIME · the clock runs."))
        draft.progressionStep = 15
        draft.weight = Exercise.Weight.none
        #expect(draft.progressionStep == 15)
        draft.counting = .distance
        #expect(draft.steps.isEmpty && draft.noStep == "none for distance")
        #expect(draft.countingLine == ExerciseFormLine("A set row reads SET · METERS."))
        draft.counting = .rounds
        #expect(draft.countingLine == ExerciseFormLine("A set row reads SET · ROUNDS."))
    }

    @Test func aNewExerciseKeepsHowItIsCountedAndItsWeight() throws {
        let form = try newForm()
        form.draft.name = "Sled Drag"
        form.draft.equipment = .sled
        form.draft.counting = .distance
        form.save()
        let added = try #require(try fixture.store.exercises().added.first)
        #expect(added.countedBy == .distance && added.weight == .whole && added.progressionStep == 5)
    }

    // MARK: - Edit exercise on one Ben added

    /// Step 2's note: a re-save reset an added exercise to reps and its weight to its equipment's.
    @Test func editingOneBenAddedKeepsHowItIsCountedAndItsWeight() throws {
        let id = try fixture.store.add(
            ExerciseFields(name: "Ring Dip", equipment: .other, countedBy: .time(clock: .hold), weight: .added))
        let added = try #require(try fixture.store.exercises().added.first { $0.id == id })
        let (detail, edit) = try editing(added)
        #expect(edit.draft.counting == .time && edit.draft.weight == .added)
        edit.draft.note = "Rings at 5"
        edit.save()
        #expect(detail.editing == nil)
        let kept = try #require(try fixture.store.exercises().added.first { $0.id == id })
        #expect(kept.countedBy == .time(clock: .hold) && kept.weight == .added)
    }

    // MARK: - Edit exercise on a built-in

    /// Nothing is lit until he taps: the helper line says what the library says, and ✓ keeps no pick of his.
    @Test func aBuiltInsRowsSayWhatTheLibrarySaysAndKeepNothingUntilTapped() throws {
        // The sheet's ✓ writes through Exercise detail, which the sheet does not hold.
        let (detail, edit) = try editing(.copenhagenPlank)
        #expect(edit.draft.counting == nil && edit.draft.weight == nil)
        #expect(edit.draft.libraryCounting == .time && edit.draft.libraryWeight == Exercise.Weight.none)
        #expect(edit.draft.countingLine == ExerciseFormLine("As the library says · ", value: "Time"))
        #expect(edit.draft.weightLine == ExerciseFormLine("As the library says · ", value: "None"))
        #expect(edit.draft.steps.map(\.title) == ["5 sec", "10 sec", "15 sec"])
        edit.draft.note = "Top leg on the bench"
        edit.save()
        #expect(detail.editing == nil)
        let kept = try #require(try fixture.store.exercises().edited["copenhagen-plank"])
        #expect(kept.countedBy == nil && kept.weight == nil)
    }

    @Test func aTapOnABuiltInsRowIsHisPickAndWinsFromThen() throws {
        let (detail, edit) = try editing(.copenhagenPlank)
        edit.draft.counting = .reps
        #expect(edit.draft.countingLine == ExerciseFormLine("A set row reads SET · REPS."))
        #expect(edit.draft.steps.isEmpty && edit.draft.noStep == "none for reps")
        edit.save()
        #expect(try fixture.store.exercises().edited["copenhagen-plank"]?.countedBy == .reps)
        detail.openEdit()
        let again = try #require(detail.editing)
        #expect(again.draft.counting == .reps && again.draft.weight == nil)
    }

    /// Time keeps the clock the library gives it: the Easy Run's time stays a tick, not clocked.
    @Test func timeTappedOnATimedBuiltInKeepsItsClock() throws {
        let (_, edit) = try editing(.easyRun)
        edit.draft.counting = .time
        #expect(edit.draft.countedBy == .time(clock: nil))
        #expect(edit.draft.countingLine == ExerciseFormLine("A set row reads SET · TIME."))
    }
}
