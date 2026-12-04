import OSLog
import Observation
import Training

/// New exercise (exercises-decisions r9a: Edit exercise's fields, empty, ✓ grey until a name; plan
/// 2026-12-02-all-exercises, rules 8 and 9): the form, "Already in your list" as the name is typed, and on ✓ the
/// write, or first the duplicate alert for a name already in the list (r10b, 19a). Opened by All exercises' +.
@Observable public final class NewExerciseModel: Identifiable {
    /// The form, empty to start with.
    public let draft: ExerciseDraft
    /// The alert ✓ raised, while it is up.
    public var duplicate: ExerciseDuplicate?
    /// A write that failed, while it is said; the form stays.
    public var failure: StorageFailure?

    private let page: AllExercisesPage
    private let storage: any ExercisesStorage
    private let finish: () -> Void
    private let open: (Exercise.ID) -> Void
    private static let logger = Logger(subsystem: "com.cadre.apex", category: "ScreenModels")

    /// `finish` closes the form once a write went through; `open` opens an exercise's Exercise detail.
    init(
        page: AllExercisesPage,
        storage: any ExercisesStorage,
        finish: @escaping () -> Void,
        open: @escaping (Exercise.ID) -> Void
    ) {
        self.page = page
        draft = ExerciseDraft(measures: page.measures)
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
        write("Add exercise") { _ = try storage.add(exercise) }
    }

    /// The alert's first button: Open closes the form and opens its Exercise detail (r10b); Unarchive brings the
    /// archived one back, then does the same (19a).
    public func keepDuplicate(_ duplicate: ExerciseDuplicate) {
        if duplicate.isArchived {
            write("Unarchive exercise") { try storage.unarchive(duplicate.id) }
            if failure == nil { open(duplicate.id) }
        } else {
            openMatch(duplicate.id)
        }
    }

    /// A match tapped (r10a): the form closes and its Exercise detail opens.
    public func openMatch(_ id: Exercise.ID) {
        finish()
        open(id)
    }

    private func write(_ title: String, _ write: () throws -> Void) {
        failure = .writing(title, logger: Self.logger, write)
        if failure == nil { finish() }
    }
}
