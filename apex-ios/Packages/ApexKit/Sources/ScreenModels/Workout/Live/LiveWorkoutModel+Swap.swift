import Core
import Foundation
import Training

/// The card's Swap and ••• › Add exercise (plan 2026-12-02-live-card-actions, section 5): both pick from All
/// exercises' list (`ExercisePicker`). Swap and Undo swap are offered only while the exercise has nothing logged
/// (NEEDS BEN): a swap would strand logged sets. Swap on an exercise Ben added replaces it (`.replace`).
extension LiveWorkoutModel {
    /// The card's middle foot pill (`ExerciseCard.swap`).
    func swapLabel(of exerciseID: Exercise.ID) -> String? {
        workout.exercises.first { $0.exercise.id == exerciseID }.flatMap {
            ExerciseCard($0, running: workout.running, measures: measures).swap
        }
    }

    /// The card's Swap: the sheet opens on every exercise not in the workout, with Add reason; Undo swap brings the
    /// planned one back, and the reason goes with the swap.
    public func swapTapped(_ exerciseID: Exercise.ID) {
        guard swapLabel(of: exerciseID) != nil,
            let entry = workout.exercises.first(where: { $0.exercise.id == exerciseID })
        else { return }
        if let planned = entry.replaced {
            guard write("Could not undo the swap", { try storage.undoSwap(of: planned.id) }) else { return }
            openExercise = planned.id
            return
        }
        openPicker(entry.isAdded ? .replace(entry.exercise) : .swap(entry.exercise))
    }

    /// ••• › Add exercise.
    public func openAdd() { openPicker(.add) }

    /// A row tapped: Swap swaps at once and the sheet closes; Add exercise picks it, or lets it go when picked. A row
    /// already in the workout picks nothing.
    public func pickRow(_ id: Exercise.ID) {
        guard let picker else { return }
        switch picker.purpose {
        case .swap(let planned):
            // One already in the workout cannot stand in for another (New exercise's matches list it).
            guard !picker.excluded.contains(id),
                write("Could not swap the exercise", { try storage.swap(planned.id, for: id, because: picker.reason) })
            else { return }
            self.picker = nil
            openExercise = id
        case .replace(let added):
            replace(added.id, with: id, excluding: picker.excluded)
        case .add:
            guard !picker.excluded.contains(id) else { return }
            self.picker?.picked = picker.picked == id ? nil : id
        }
    }

    /// Do it next (`next`), after the slot he is in, or Add to end: the pick joins the workout in one write, its
    /// card open.
    public func addPicked(next: Bool) {
        guard let id = picker?.picked else { return }
        var order: [Exercise.ID]?
        if next {
            var slots = workout.slots.map(\.id)
            let current = workout.slots.firstIndex { !$0.isFinished }.map { $0 + 1 } ?? slots.count
            slots.insert(id, at: current)
            order = slots
        }
        // Its plan is kept with it, from its last time, read now if the workout has not read it yet: a plan from a
        // failed read would be kept for good, so then nothing is added.
        guard readHistories(of: [id].filter { !historiesRead.contains($0) }) else { return }
        guard write("Could not add the exercise", { try storage.addToWorkout(id, plan: plan(for: id), order: order) })
        else { return }
        picker = nil
        openExercise = id
        show(.exercises)
    }

    /// Swap on an added exercise: `id` takes its place, planned from its own last time as Add exercise plans it,
    /// and its card opens. Its last time is read first: a plan from a failed read would be kept for good.
    private func replace(_ added: Exercise.ID, with id: Exercise.ID, excluding excluded: Set<Exercise.ID>) {
        guard !excluded.contains(id), readHistories(of: [id].filter { !historiesRead.contains($0) }) else { return }
        guard write("Could not swap the exercise", { try storage.replaceAdded(added, with: id, plan: plan(for: id)) })
        else { return }
        picker = nil
        openExercise = id
    }

    /// What an exercise coming into the workout is planned with: its last time's sets, or, never done, sets
    /// counted as it says, one without a program (a set is added from the card at any time) and three in a
    /// program's workout.
    private func plan(for id: Exercise.ID) -> WorkoutChange.Plan {
        WorkoutChange.Plan(
            last: last[id],
            countedBy: picker?.page.exercise(id)?.countedBy ?? .reps,
            neverDone: addsSetsAnytime ? 1 : WorkoutChange.Plan.setsWhenNeverDone)
    }

    /// ✕, a swipe down, from the list or from New exercise's form: nothing changes.
    public func closePicker() {
        picker = nil
        newExercise = nil
    }

    /// The sheet's change to the picker (its search): taken only while that picker is open. A field writes once
    /// more as its sheet leaves; taken after a pick or ✕, that late change opened the picker again (`changeNote`).
    public func changePicker(_ changed: ExercisePicker) {
        guard picker?.purpose == changed.purpose else { return }
        picker = changed
    }

    /// The picker, read now, on its list; false, said, when the read fails.
    @discardableResult
    func openPicker(_ purpose: ExercisePicker.Purpose) -> Bool {
        newExercise = nil
        do {
            let page = try AllExercisesModel.page(
                storage, (program.map { [$0] } ?? []) + Program.builtIn, Day(now(), in: zone()))
            // The planned exercises stood in for are the workout's still: Undo swap brings them back.
            let held = workout.exercises.map(\.exercise.id)
            let swappedOut = workout.exercises.compactMap(\.replaced?.id)
            picker = ExercisePicker(purpose, page: page, excluding: Set(held), swappedOut: Set(swappedOut))
            return true
        } catch {
            failureTitle = "Could not read your exercises"
            failure = StorageFailure(reason: String(describing: error))
            return false
        }
    }

    /// Reads what `ids` did the last time and their PR histories, for exercises that came into the workout. A read
    /// that fails is said; the card then starts empty.
    /// Reads the last times and lift histories of `ids`; false, said, when the read fails, so they are read again
    /// next time.
    @discardableResult
    func readHistories(of ids: [Exercise.ID]) -> Bool {
        guard !ids.isEmpty else { return true }
        do {
            last.merge(try storage.lastTimes(of: ids)) { _, new in new }
            histories.merge(try storage.liftHistories(of: ids)) { _, new in new }
            historiesRead.formUnion(ids)
            return true
        } catch {
            failureTitle = "Could not read your last sets"
            failure = StorageFailure(reason: String(describing: error))
            return false
        }
    }
}
