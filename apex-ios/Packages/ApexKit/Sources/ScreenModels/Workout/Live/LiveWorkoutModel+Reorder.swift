import Training

/// ••• › Reorder (the live demo's Reorder; workout-decisions turn 416, Locked): a large sheet of the slots, the
/// finished under Done and the rest dragged under Remaining; ✓ keeps the order and lands on the Exercises part.
extension LiveWorkoutModel {
    /// ••• › Reorder: the sheet opens on the workout as it stands.
    public func openReorder() {
        reorderSheet = ReorderSheet(workout, roundNote: roundNote(ofSuperset:))
    }

    /// A row picked up: Ben's light tap (`WorkoutMoment.reorder`).
    public func liftRow() { felt(.reorder) }

    /// A row dropped at place `index` of the remaining: the light tap again.
    public func dropRow(_ id: Exercise.ID, at index: Int) {
        reorderSheet?.move(id, to: index)
        felt(.reorder)
    }

    /// ✓: the finished slots keep their places and the remaining fill the others in the order dragged (`reDone`),
    /// kept in one write, and the Exercises part shows. A write that fails is said and the sheet stays open.
    public func keepReorder() {
        guard let reorderSheet else { return }
        for id in reorderSheet.binned {
            guard write("Could not remove the exercise", { try storage.removeFromWorkout(id) }) else { return }
        }
        let order = workout.order(remaining: reorderSheet.remaining.map(\.id))
        guard write("Could not keep the order", { try storage.reorder(order) }) else { return }
        self.reorderSheet = nil
        show(.exercises)
    }

    /// The bin on an added row (the demo swipes it left; here a button: NEEDS BEN).
    public func binRow(_ id: Exercise.ID) { reorderSheet?.bin(id) }

    /// ✕, a swipe down: nothing is kept.
    public func cancelReorder() { reorderSheet = nil }
}
