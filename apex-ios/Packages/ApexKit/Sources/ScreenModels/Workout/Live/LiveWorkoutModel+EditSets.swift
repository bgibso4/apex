import Training

/// ••• › Edit sets (plan 2026-12-03-edit-sets; Ben, 2026-12-03: "Yeah D for edit sets"): the Exercises part turns
/// into an edit view in place, as Session detail turns into Edit session. A set not logged can be taken away, a set
/// added after the last; ✓ keeps them in one write, ✕ keeps nothing.
extension LiveWorkoutModel {
    public var isEditingSets: Bool { setsDraft != nil }

    /// The workout as the edit view draws it: as ✓ would keep it. Outside the edit view, the workout.
    public var shownWorkout: LiveWorkout {
        guard let setsDraft, !setsDraft.isEmpty else { return workout }
        return LiveWorkout(
            program: program,
            session: session,
            record: record.applying(Array(setsDraft.values)),
            maxes: maxes,
            last: last,
            histories: histories
        )
    }

    /// ✓ is blue once something would change, grey until then.
    public var canKeepSets: Bool { setsDraft?.values.contains(where: \.isChange) == true }

    /// ••• › Edit sets: opens on the Exercises part, nothing changed.
    public func editSets() {
        setsDraft = [:]
        show(.exercises)
    }

    /// Whether set `number` of `exerciseID`, as the edit view shows it, can be taken away: one not logged and not
    /// running, while the exercise keeps at least one set.
    public func canRemoveSet(_ exerciseID: Exercise.ID, _ number: Int) -> Bool {
        guard
            isEditingSets,
            let entry = shownWorkout.exercises.first(where: { $0.exercise.id == exerciseID }),
            let row = entry.rows.first(where: { $0.number == number }), !row.isLogged, entry.rows.count > 1
        else { return false }
        let running = shownWorkout.running
        return !(running?.exerciseID == exerciseID && running?.number == number)
    }

    /// A set's bin: the set goes from the draft and the sets after it close up.
    public func removeSet(_ exerciseID: Exercise.ID, _ number: Int) {
        guard canRemoveSet(exerciseID, number) else { return }
        change(exerciseID) { $0.remove(number) }
    }

    /// Add set: a set after the last, not logged, with the last set's numbers.
    public func addSet(_ exerciseID: Exercise.ID) {
        guard isEditingSets, let last = shownWorkout.exercises.first(where: { $0.exercise.id == exerciseID })?.rows.last
        else { return }
        change(exerciseID) { $0.add(last.values) }
    }

    /// ✓: every exercise's change in one write, then the view closes and the workout reads again. A write that
    /// fails is said and the view stays.
    public func keepSets() {
        guard let setsDraft else { return }
        let edits = setsDraft.values.filter(\.isChange).sorted { $0.exerciseID < $1.exerciseID }
        guard !edits.isEmpty else {
            self.setsDraft = nil
            return
        }
        guard write("Could not keep the sets", { try storage.editSets(edits) }) else { return }
        self.setsDraft = nil
        felt(.setsKept)
    }

    /// ✕: with nothing changed it closes; with a change it asks first (Edit session's rule).
    public func closeSets() {
        if canKeepSets { isAskingToDiscardSets = true } else { setsDraft = nil }
    }

    /// Discard Changes, confirmed: the draft goes, nothing is written.
    public func discardSets() {
        isAskingToDiscardSets = false
        setsDraft = nil
    }

    private func change(_ exerciseID: Exercise.ID, _ edit: (inout SetsEdit) -> Void) {
        guard var draft = setsDraft,
            let rows = workout.exercises.first(where: { $0.exercise.id == exerciseID })?.rows
        else { return }
        var changed = draft[exerciseID] ?? SetsEdit(unchanged: exerciseID, count: rows.count)
        edit(&changed)
        draft[exerciseID] = changed
        setsDraft = draft
        felt(.setsChanged)
    }
}
