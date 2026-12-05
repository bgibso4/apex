import Training

/// ••• › Edit sets (plan 2026-12-03-edit-sets; Ben, 2026-12-03: "Yeah D for edit sets"): the Exercises part turns
/// into an edit view in place, as Session detail turns into Edit session. A set not logged can be taken away, a set
/// added after the last; ✓ keeps them in one write, ✕ keeps nothing.
extension LiveWorkoutModel {
    public var isEditingSets: Bool { setsDraft != nil }

    /// The workout as the edit view draws it: as ✓ would keep it. Outside the edit view, the workout.
    public var shownWorkout: LiveWorkout {
        guard let setsDraft, !setsDraft.isEmpty else { return workout }
        return built(record.applying(Array(setsDraft.values)))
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
        guard isEditingSets else { return false }
        let shown = shownWorkout
        guard
            let entry = shown.exercises.first(where: { $0.exercise.id == exerciseID }),
            let row = entry.rows.first(where: { $0.number == number }), !row.isLogged, entry.rows.count > 1
        else { return false }
        let running = shown.running
        return !(running?.exerciseID == exerciseID && running?.number == number)
    }

    /// What keeps each of the edit view's rows its own while the sets after a removed one close up (the README's
    /// locked moment: the removed set slides out, the rows below rise into its place): the number a set had before
    /// the edit; for an added set, its number past them all (`before + number`). Outside the edit view, its number.
    package func setKey(_ exerciseID: Exercise.ID, _ number: Int) -> Int {
        guard let edit = setsDraft?[exerciseID] else { return number }
        return edit.numberBefore(number) ?? edit.before + number
    }

    /// A set's bin: the set goes from the draft and the sets after it close up.
    public func removeSet(_ exerciseID: Exercise.ID, _ number: Int) {
        guard canRemoveSet(exerciseID, number) else { return }
        change(exerciseID) { $0.remove(number) }
    }

    /// Add set at the open card's foot, with no Edit sets first: only in a workout without a program, where nearly
    /// every set is one he adds himself (Ben, pick 6: "Always shown here"). A program's workout keeps Edit sets.
    public var addsSetsAnytime: Bool { program == nil }

    /// Add set: a set after the last, not logged, with the last set's numbers. In the edit view it joins the draft;
    /// outside it, in a workout without a program, it is written at once.
    public func addSet(_ exerciseID: Exercise.ID) {
        if !isEditingSets, addsSetsAnytime {
            guard let rows = workout.exercises.first(where: { $0.exercise.id == exerciseID })?.rows,
                let last = rows.last
            else { return }
            var edit = SetsEdit(exerciseID: exerciseID, count: rows.count)
            edit.add(last.values)
            guard write("Could not add the set", { try storage.editSets([edit]) }) else { return }
            felt(.setsChanged)
            return
        }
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
        var changed = draft[exerciseID] ?? SetsEdit(exerciseID: exerciseID, count: rows.count)
        edit(&changed)
        draft[exerciseID] = changed
        setsDraft = draft
        felt(.setsChanged)
    }
}
