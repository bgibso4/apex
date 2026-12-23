import Observation
import Training

/// Edit exercise (APEX README, "Editing an exercise"; exercise turns 31b, 32b, 35b, 36b, 37a), opened from Exercise
/// detail's •••: the exercise's form as it is now (`ExerciseDraft`, New exercise's), Lift type's line saying what
/// Automatic means for this exercise, and ✓, which keeps the whole form.
@Observable public final class EditExerciseModel: Identifiable {
    /// What Automatic works out to for this exercise, and why.
    public struct Automatic: Sendable {
        let isMainLift: Bool
        /// The program the app is on, when it holds the exercise: Automatic follows it.
        let program: String?
    }

    public let draft: ExerciseDraft
    /// A write that failed, while it is said; the form stays.
    public var failure: StorageFailure?
    private let automatic: Automatic
    private let keep: (ExerciseFields) -> StorageFailure?

    /// The form opens on `fields` (`ExerciseCatalog.fields(of:)`), a built-in's rows on its `library`. `keep`
    /// writes the form and closes the sheet once it went through; it returns the failure otherwise.
    init(
        _ fields: ExerciseFields,
        library: Exercise?,
        automatic: Automatic,
        measures: Measures,
        keep: @escaping (ExerciseFields) -> StorageFailure?
    ) {
        draft = ExerciseDraft(fields, library: library.map(ExerciseDraft.Library.init), measures: measures)
        self.automatic = automatic
        self.keep = keep
    }

    /// Lift type's line, as the demo words it.
    public var typeLine: String {
        switch draft.liftType {
        case .mainLift: "Always a main lift, whatever the program."
        case .accessory: "Always an accessory, whatever the program."
        case .automatic:
            switch (automatic.program, automatic.isMainLift) {
            case (let program?, true): "\(program) treats this as a main lift."
            case (let program?, false): "\(program) treats this as an accessory."
            case (nil, true): "A main lift by default."
            case (nil, false): "An accessory by default."
            }
        }
    }

    /// ✓: keeps the form, once it has a name.
    public func save() {
        guard draft.canSave else { return }
        failure = keep(draft.fields)
    }
}
