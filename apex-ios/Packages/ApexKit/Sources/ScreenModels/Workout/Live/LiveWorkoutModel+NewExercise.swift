import Training

/// A new exercise from inside Swap and Add exercise (Ben's pick C, 2026-12-04: "C, on no match, with the form";
/// `docs/decisions/2026-12-04-new-exercise-in-picker/`). When the search finds nothing, its row opens New exercise's
/// form, All exercises' own (`NewExerciseModel`), as a page pushed inside the picker's sheet with the typed name,
/// never as a sheet on it. ✓ makes it: Add exercise lists it first, picked and tagged "New" (n-a-saved); Swap swaps
/// it in at once. A match tapped, or the duplicate alert's Open or Unarchive, picks the one that exists instead.
extension LiveWorkoutModel {
    /// The row New exercise "<typed name>": the form opens with that name.
    public func newExerciseTapped() {
        guard let picker, let name = picker.newExerciseName else { return }
        newExercise = NewExerciseModel(
            name: name,
            page: picker.page,
            storage: storage,
            finish: { [weak self] made in
                self?.newExercise = nil
                if let made { self?.pick(made, isNew: true) }
            },
            open: { [weak self] in self?.pick($0, isNew: false) }
        )
    }

    /// The form's back chevron: the list, as it was left.
    public func closeNewExercise() { newExercise = nil }

    /// The list read again, so an exercise just made or unarchived is in it, with the filter and order he chose and
    /// the search cleared (n-a-saved); an archived match is brought back first, as the duplicate alert's Unarchive
    /// does. Then Swap swaps it in, and Add exercise lists it first and picks it (one in today's workout shows,
    /// dimmed, and is not picked). A read that fails closes the sheet: a stale list would offer the name again.
    private func pick(_ id: Exercise.ID, isNew: Bool) {
        guard let left = picker else { return }
        var read = openPicker(left.purpose)
        if read, picker?.page.item(id)?.archivedOn != nil {
            guard write("Could not unarchive the exercise", { try storage.unarchive(id) }) else { return }
            read = openPicker(left.purpose)
        }
        guard read, var picker else {
            closePicker()
            return
        }
        picker.filter = left.filter
        picker.order = left.order
        picker.reason = left.reason
        picker.brought = id
        picker.broughtIsNew = isNew
        self.picker = picker
        pickRow(id)
    }
}
