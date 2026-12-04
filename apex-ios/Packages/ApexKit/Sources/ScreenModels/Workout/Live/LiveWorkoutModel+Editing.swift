import Training

/// The live workout's second part: the set editor and the RPE row (APEX README, "Workout session, set editor",
/// "RPE row"). Each change is written as it happens, as every other is.
extension LiveWorkoutModel {
    // MARK: The set editor

    /// A tap on a set's weight, reps, distance or time: the editor opens on its numbers. The set running opens
    /// nothing: its time is the clock's until it stops; nor does any set in Edit sets, where they are plain numbers.
    public func edit(_ exerciseID: Exercise.ID, set number: Int) {
        guard !isEditingSets, workout.running.map({ $0.exerciseID != exerciseID || $0.number != number }) ?? true else {
            return
        }
        openEditor(exerciseID, set: number, ticksOnKeep: false)
    }

    /// The editor on a set, for a tap on its numbers, or for a tick on it while it cannot be logged yet
    /// (`ticksOnKeep`: ✓ then does what the tick meant).
    func openEditor(_ exerciseID: Exercise.ID, set number: Int, ticksOnKeep: Bool) {
        guard
            let entry = workout.exercises.first(where: { $0.exercise.id == exerciseID }),
            let row = entry.rows.first(where: { $0.number == number })
        else { return }
        editor = SetEditor(entry, number: number, values: row.values, measures: measures, ticksOnKeep: ticksOnKeep)
    }

    /// ✓: the numbers are kept for the set, or for it and every later set not logged (`SetEditor.Scope`), each
    /// staying logged or not; an editor a tick opened then logs its set, or starts it on a timed card. A field that holds no number keeps
    /// nothing; a write that fails is said; either way the editor stays open.
    public func saveEdit() {
        guard
            let editor, editor.canKeep,
            let entry = workout.exercises.first(where: { $0.exercise.id == editor.exerciseID })
        else { return }
        // The set running is never changed: its time is the clock's until it stops (the review of B2b).
        let running = workout.running.flatMap { $0.exerciseID == editor.exerciseID ? $0.number : nil }
        let values = Dictionary(
            uniqueKeysWithValues: entry.rows.filter { editor.keeps($0) && $0.number != running }
                .map { ($0.number, editor.applied(to: $0.values)) })
        guard write("Could not keep the set", { try storage.saveSets(exerciseID: editor.exerciseID, values) }) else {
            return
        }
        self.editor = nil
        guard editor.ticksOnKeep else { return }
        if entry.isClocked {
            start(editor.exerciseID, set: editor.number)
        } else {
            log(editor.exerciseID, set: editor.number)
        }
    }

    /// The close button, a swipe down or a tap outside: nothing is kept.
    public func cancelEdit() { editor = nil }

    /// The sheet's change to the editor: taken only while that set's editor is open. A typed field ends its editing
    /// as the sheet leaves and writes once more after ✓ or close has shut it; taken, that late change opened the
    /// sheet again on the same set, again and again (Ben's recording from the phone, 2026-12-01).
    public func change(_ changed: SetEditor) {
        guard let editor, editor.exerciseID == changed.exerciseID, editor.number == changed.number else { return }
        self.editor = changed
    }

    // MARK: The Note sheet

    /// The card's Note, or a tap on the note it shows: the sheet opens on the note there.
    public func openNote(_ exerciseID: Exercise.ID) {
        guard let entry = workout.exercises.first(where: { $0.exercise.id == exerciseID }) else { return }
        noteSheet = NoteSheet(entry.exercise, note: record.notes.read(exerciseID))
    }

    /// ✓: the draft is kept trimmed, a blank one taking the note away. A write that fails is said and the sheet
    /// stays open.
    public func saveNote() {
        guard let noteSheet else { return }
        guard write("Could not keep the note", { try storage.note(exerciseID: noteSheet.exerciseID, noteSheet.kept) })
        else { return }
        self.noteSheet = nil
    }

    /// ✕, a swipe down or a tap outside: nothing is kept.
    public func cancelNote() { noteSheet = nil }

    /// The sheet's change to the draft: taken only while that exercise's sheet is open. The field ends its editing
    /// as the sheet leaves and writes once more after ✓ or ✕ has shut it; taken, that late change opened the sheet
    /// again, again and again (Ben on the phone, 2026-12-03), as the set editor's did (`change(_:)`).
    public func changeNote(_ changed: NoteSheet) {
        guard noteSheet?.exerciseID == changed.exerciseID else { return }
        noteSheet = changed
    }

    // MARK: The RPE row

    /// The RPE row's scale, by 1 (APEX README, "Workout session, RPE row").
    public static let ratings = 6...10

    /// A step of the RPE row: written as it is set (6 to 10).
    public func rate(_ exerciseID: Exercise.ID, rpe: Int) {
        guard workout.exercises.first(where: { $0.exercise.id == exerciseID })?.rpe != rpe else { return }
        if write("Could not rate the exercise", { try storage.rate(exerciseID: exerciseID, rpe: rpe) }) {
            felt(.rpeStep)
        }
    }

    /// The system slider's thumb, drawn at 6 before any rating, touched and let go without moving: an unrated
    /// exercise is rated 6, with no step's tap (the lab's slider: the first touch on 6 is no step). A rating
    /// already given stays.
    public func rateUntouched(_ exerciseID: Exercise.ID) {
        guard let entry = workout.exercises.first(where: { $0.exercise.id == exerciseID }), entry.rpe == nil else {
            return
        }
        // The failure is said by `write`'s alert; nothing follows from it here.
        _ = write("Could not rate the exercise") {
            try storage.rate(exerciseID: exerciseID, rpe: Self.ratings.lowerBound)
        }
    }

    /// The slider let go with a rating: the card closes and the next opens. Let go with none, or with the
    /// progression prompt asking, it stays (the prompt holds it open until it is answered or left).
    public func ratingLetGo(_ exerciseID: Exercise.ID) {
        guard
            let entry = workout.exercises.first(where: { $0.exercise.id == exerciseID }), entry.rpe != nil,
            !entry.isAsking, openExercise == exerciseID
        else { return }
        handOnAfterRating(entry)
    }

    /// The card closes, and the next opens: a superset's next member with a set left, else the first exercise not
    /// finished, else none (the live demo). With none, the Post-workout part shows by itself when the session has
    /// one (Ben, 2026-12-01: "it should immediately switch you over to that post-workout tab after you fill in
    /// the RPE").
    func handOnAfterRating(_ entry: LiveWorkout.Entry) {
        openExercise = entry.superset.flatMap(workout.openMember(ofSuperset:)) ?? workout.firstUnfinished
        if openExercise == nil, parts.contains(.postWorkout) { show(.postWorkout) }
    }

    /// Every set logged and no rating yet: its card stays open on the RPE row.
    func isWaitingForRating(_ exerciseID: Exercise.ID) -> Bool {
        workout.exercises.first { $0.exercise.id == exerciseID }.map { $0.isFinished && $0.rpe == nil } ?? false
    }
}
