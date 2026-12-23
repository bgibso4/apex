import Training

/// ••• › Reorder (the live demo's Reorder; workout-decisions turn 416, Locked): the Exercises part turns into its
/// reorder state in place, as Edit sets does (Ben, 2026-12-22: "click the re-order menu options but then just re-order
/// on the screen instead of in that new sheet"): the finished slots under Done and the rest dragged under Remaining;
/// ✓ keeps the order, ✕ keeps nothing.
extension LiveWorkoutModel {
    /// The Exercises part is in its reorder state.
    public var isReordering: Bool { reorder != nil }

    /// ••• › Reorder: the Exercises part shows, in its reorder state, on the workout as it stands.
    public func openReorder() {
        // One edit of the workout at a time: Edit sets' bar hides •••, and the model holds the rule too.
        guard !isEditingSets else { return }
        reorder = ReorderDraft(workout, roundNote: roundNote(ofSuperset:))
        show(.exercises)
    }

    /// A row picked up: Ben's light tap (`WorkoutMoment.reorder`).
    public func liftRow() { felt(.reorder) }

    /// A row dropped at place `index` of the remaining: the light tap again.
    public func dropRow(_ id: Exercise.ID, at index: Int) {
        reorder?.move(id, to: index)
        felt(.reorder)
    }

    /// ✓: the finished slots keep their places and the remaining fill the others in the order dragged (`reDone`),
    /// kept in one write, and the cards show again. A write that fails is said and the reorder state stays.
    public func keepReorder() {
        guard let reorder else { return }
        let binned = reorder.binned
        let order = workout.order(remaining: reorder.remaining.map(\.id)).filter { !binned.contains($0) }
        guard write("Could not keep the order", { try storage.reorder(order, removing: binned) }) else { return }
        self.reorder = nil
    }

    /// The bin on an added row (the demo swipes it left; here a button: NEEDS BEN).
    public func binRow(_ id: Exercise.ID) { reorder?.bin(id) }

    /// ✕: nothing is kept.
    public func cancelReorder() { reorder = nil }
}
