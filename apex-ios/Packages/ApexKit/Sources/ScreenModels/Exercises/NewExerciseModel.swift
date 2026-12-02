import Core
import OSLog
import Observation
import Training

/// New exercise (exercises-decisions r9a: Edit exercise's fields, empty, ✓ grey until a name; plan
/// 2026-12-02-all-exercises, rules 8 and 9): the form, "Already in your list" as the name is typed, and on ✓ the
/// write, or first the duplicate alert for a name already in the list (r10b, 19a). Opened by All exercises' +.
@Observable public final class NewExerciseModel: Identifiable {
    public var name = ""
    /// The Body part pills: the app's muscles (rule 8), any number.
    public private(set) var muscles: Set<Muscle> = []
    /// Nil until one is chosen from the menu.
    public var equipment: Equipment?
    public var liftType = LiftType.automatic
    /// Pounds: 2.5, 5 or 10.
    public var progressionStep = 5.0
    public var note = ""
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
        self.storage = storage
        self.finish = finish
        self.open = open
    }

    /// ✓ is blue: the name holds more than spaces.
    public var canSave: Bool { !trimmed(name).isEmpty }

    public var matches: ExerciseMatches { page.matches(for: name) }

    public func toggle(_ muscle: Muscle) {
        if muscles.contains(muscle) { muscles.remove(muscle) } else { muscles.insert(muscle) }
    }

    /// ✓: asks first for a name already in the list, else keeps the exercise.
    public func save() {
        guard canSave else { return }
        if let match = page.exact(name) {
            duplicate = ExerciseDuplicate(match)
        } else {
            addAnyway()
        }
    }

    /// Keeps the exercise whatever its name.
    public func addAnyway() {
        let note = trimmed(note)
        let exercise = NewExercise(
            name: trimmed(name),
            muscles: muscles,
            equipment: equipment,
            liftType: liftType,
            progressionStep: progressionStep,
            note: note.isEmpty ? nil : note
        )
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

    private func trimmed(_ text: String) -> String { text.trimmingCharacters(in: .whitespacesAndNewlines) }
}
