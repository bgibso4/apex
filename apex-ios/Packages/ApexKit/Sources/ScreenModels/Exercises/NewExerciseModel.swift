import OSLog
import Observation
import Training

/// New exercise (exercises-decisions r9a: Edit exercise's fields, empty, ✓ grey until a name; plan
/// 2026-12-02-all-exercises, rules 8 and 9): the form, "Already in your list" as the name is typed, and on ✓ the
/// write, or first the duplicate alert for a name already in the list (r10b, 19a). Opened by All exercises' +, and
/// from the live workout's picker with the name its search found nothing for (Ben's pick C, 2026-12-04).
@Observable public final class NewExerciseModel: Identifiable {
    /// The form, empty to start with but for the name it was opened with.
    public let draft: ExerciseDraft
    /// The alert ✓ raised, while it is up.
    public var duplicate: ExerciseDuplicate?
    /// A write that failed, while it is said; the form stays.
    public var failure: StorageFailure?

    private let page: AllExercisesPage
    private let storage: any ExercisesStorage
    private let finish: (Exercise.ID?) -> Void
    private let open: (Exercise.ID) -> Void
    private static let logger = Logger(subsystem: "com.cadre.apex", category: "ScreenModels")

    /// `finish` closes the form once a write went through, with the exercise it made (nil when it made none); `open`
    /// shows an exercise that exists: its Exercise detail from All exercises, picked from the live workout's picker.
    init(
        name: String = "",
        page: AllExercisesPage,
        storage: any ExercisesStorage,
        finish: @escaping (Exercise.ID?) -> Void,
        open: @escaping (Exercise.ID) -> Void
    ) {
        self.page = page
        draft = ExerciseDraft(measures: page.measures)
        draft.name = name
        self.storage = storage
        self.finish = finish
        self.open = open
    }

    public var matches: ExerciseMatches { page.matches(for: draft.name) }

    /// ✓: asks first for a name already in the list, else keeps the exercise.
    public func save() {
        guard draft.canSave else { return }
        if let match = page.exact(draft.name) {
            duplicate = ExerciseDuplicate(match)
        } else {
            addAnyway()
        }
    }

    /// Keeps the exercise whatever its name.
    public func addAnyway() {
        let exercise = draft.fields
        var made: Exercise.ID?
        if write("Add exercise", { made = try storage.add(exercise) }) { finish(made) }
    }

    /// The alert's first button: Open closes the form and opens its Exercise detail (r10b); Unarchive brings the
    /// archived one back, then does the same (19a).
    public func keepDuplicate(_ duplicate: ExerciseDuplicate) {
        if duplicate.isArchived {
            guard write("Unarchive exercise", { try storage.unarchive(duplicate.id) }) else { return }
            openMatch(duplicate.id)
        } else {
            openMatch(duplicate.id)
        }
    }

    /// A match tapped (r10a): the form closes and the match is shown (`open`).
    public func openMatch(_ id: Exercise.ID) {
        finish(nil)
        open(id)
    }

    /// True once `write` went through; a failure is said and the form stays.
    private func write(_ title: String, _ write: () throws -> Void) -> Bool {
        failure = .writing(title, logger: Self.logger, write)
        return failure == nil
    }
}
