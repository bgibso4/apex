import Observation
import Training

/// New exercise's and Edit exercise's form, as it is being filled in (APEX README, "Editing an exercise": Name, Body
/// part, Equipment, Lift type, Progression step, Note; the exercise form page, 2026-12-23, A: Counted by and Weight
/// under Equipment). One draft for both sheets: New exercise's is Edit's, empty (exercises-decisions r9a).
@Observable public final class ExerciseDraft {
    /// What the library says of a built-in's counting and weight: its form's two rows show it until Ben taps.
    public struct Library: Sendable {
        let countedBy: Exercise.CountedBy
        let weight: Exercise.Weight

        public init(_ exercise: Exercise) {
            countedBy = exercise.countedBy
            weight = exercise.weight
        }
    }

    public var name: String
    /// The Body part pills: the app's muscles (all-exercises plan, rule 8), any number.
    public private(set) var muscles: Set<Muscle>
    /// Nil until one is chosen from the menu. Bodyweight takes the weight away from one with no library (the
    /// catalogue page, 2026-12-22: "Choosing Bodyweight still sets Weight to None for you, as today; you can
    /// change it").
    public var equipment: Equipment? {
        didSet {
            if library == nil, equipment == .bodyweight, oldValue != .bodyweight { weight = Exercise.Weight.none }
        }
    }
    public var liftType: LiftType
    /// Pounds, or seconds for an exercise counted by time.
    public var progressionStep: Double
    public var note: String
    /// How a set is counted, as Ben picked it; nil, on a built-in, until he taps: the library's.
    public private(set) var countedBy: Exercise.CountedBy? { didSet { stepFollows() } }
    /// What weight a set takes, as Ben picked it; nil, on a built-in, until he taps: the library's.
    public var weight: Exercise.Weight? { didSet { stepFollows() } }
    /// The built-in's library; nil for one Ben added and for New exercise.
    private let library: Library?
    /// The Progression step's kind the form last showed: a change of kind puts the step back to its first.
    @ObservationIgnored private var shownStep: StepKind = .none
    /// The Weight setting: a step in pounds is written in it, and Added to body's example.
    private let measures: Measures

    /// The draft of `fields`; with none, the empty form New exercise opens on (Reps, Whole load, 5 lb,
    /// Automatic). `library` is a built-in's, whose rows start empty.
    public init(_ fields: ExerciseFields? = nil, library: Library? = nil, measures: Measures) {
        name = fields?.name ?? ""
        muscles = fields?.muscles ?? []
        equipment = fields?.equipment
        liftType = fields?.liftType ?? .automatic
        progressionStep = fields?.progressionStep ?? 5
        note = fields?.note ?? ""
        countedBy = fields == nil ? .reps : fields?.countedBy
        weight = fields == nil ? .whole : fields?.weight
        self.library = library
        self.measures = measures
        shownStep = stepKind
    }

    /// ✓ is blue: the name holds more than spaces.
    public var canSave: Bool { !Self.trimmed(name).isEmpty }

    // MARK: - Counted by and Weight

    /// Counted by's lit segment; nil, on a built-in, until he taps. Time keeps the clock it has, else moves by 5 s
    /// (the catalogue page: "A timed exercise you add moves by 5 s").
    public var counting: ExerciseCounting? {
        get { countedBy.map(ExerciseCounting.init) }
        set {
            countedBy = newValue.map { counting in
                switch counting {
                case .reps: .reps
                case .time: if case .time = countedAs { countedAs } else { .time(clock: .hold) }
                case .distance: .distance
                case .rounds: .round
                }
            }
        }
    }

    /// The segments drawn brighter while nothing is lit: the library's.
    public var libraryCounting: ExerciseCounting? { library.map { ExerciseCounting($0.countedBy) } }
    public var libraryWeight: Exercise.Weight? { library?.weight }

    /// Weight's segments.
    public static let weights: [(title: String, value: Exercise.Weight)] = [
        ("None", .none), ("Whole load", .whole), ("Added to body", .added),
    ]

    /// Counted by's helper line: the set row it makes, or what the library says.
    public var countingLine: ExerciseFormLine {
        if countedBy == nil, let library { return Self.asTheLibrarySays(ExerciseCounting(library.countedBy).title) }
        let load =
            switch weighed {
            case .none: ""
            case .whole: "WEIGHT · "
            case .added: "ADDED · "
            }
        let clock = if case .time(clock: .some) = countedAs { " · the clock runs" } else { "" }
        return ExerciseFormLine("A set row reads SET · \(load)\(ExerciseCounting(countedAs).heading)\(clock).")
    }

    /// Weight's helper line: what the choice means, or what the library says.
    public var weightLine: ExerciseFormLine {
        if weight == nil, let library { return Self.asTheLibrarySays(Self.title(of: library.weight)) }
        return switch weighed {
        case .none: ExerciseFormLine("No weight column.")
        case .whole: ExerciseFormLine("The weight you lift: bar, dumbbell or stack.")
        case .added:
            ExerciseFormLine(
                "Your body plus what you add, shown “\(measures.loadWithUnit(25, typed: 10, as: .added))”.")
        }
    }

    // MARK: - Progression step

    /// Progression step's segments, following Counted by and Weight: seconds for a time, 5 · 10 · 15 sec (Exercise
    /// turn 35b; the timed progression steps the time, weight or not: plan 2026-12-03-timed-progression); pounds
    /// for reps with a weight; none otherwise, which the prompt never steps. A step is kept in pounds, as the
    /// table's 2.5, 5 and 10 lb, and written in the Weight setting as what it adds: "1.1 kg" for 2.5 lb (units
    /// plan, NEEDS BEN 3: steps of their own in kilograms would be a stored step of their own).
    public var steps: [(title: String, value: Double)] {
        switch stepKind {
        case .seconds: [("5 sec", 5), ("10 sec", 10), ("15 sec", 15)]
        case .pounds: [2.5, 5, 10].map { (measures.weightWithUnit($0), $0) }
        case .none: []
        }
    }

    /// Progression step's helper line; nil with no step.
    public var stepLine: String? {
        switch stepKind {
        case .seconds: "What “Felt easy” adds to the time and “Felt hard” takes off."
        case .pounds: "What “Felt easy” adds and “Felt hard” takes off."
        case .none: nil
        }
    }

    /// Progression step's label aside when it has none: "none for distance".
    public var noStep: String? {
        stepKind == .none ? "none for \(ExerciseCounting(countedAs).title.lowercased())" : nil
    }

    public func toggle(_ muscle: Muscle) {
        if muscles.contains(muscle) { muscles.remove(muscle) } else { muscles.insert(muscle) }
    }

    /// What ✓ keeps: the name and the note trimmed, a note of only spaces none; Counted by and Weight as picked.
    public var fields: ExerciseFields {
        let note = Self.trimmed(note)
        return ExerciseFields(
            name: Self.trimmed(name),
            muscles: muscles,
            equipment: equipment,
            liftType: liftType,
            progressionStep: progressionStep,
            note: note.isEmpty ? nil : note,
            countedBy: countedBy,
            weight: weight
        )
    }

    // MARK: - What the rows work out to

    private enum StepKind { case pounds, seconds, none }

    /// How a set is counted: his pick, else the library's.
    private var countedAs: Exercise.CountedBy { countedBy ?? library?.countedBy ?? .reps }
    /// What weight a set takes: his pick, else the library's.
    private var weighed: Exercise.Weight { weight ?? library?.weight ?? .whole }

    private var stepKind: StepKind {
        switch countedAs {
        case .time: .seconds
        case .reps where weighed != .none: .pounds
        default: .none
        }
    }

    /// A change of the step's kind puts it back to its first, 5 lb or 5 sec (the catalogue page: "changing Counted
    /// by resets the step to that kind's default").
    private func stepFollows() {
        guard stepKind != shownStep else { return }
        shownStep = stepKind
        progressionStep = 5
    }

    private static func asTheLibrarySays(_ value: String) -> ExerciseFormLine {
        ExerciseFormLine("As the library says · ", value: value)
    }

    private static func title(of weight: Exercise.Weight) -> String {
        weights.first { $0.value == weight }?.title ?? ""
    }

    private static func trimmed(_ text: String) -> String { text.trimmingCharacters(in: .whitespacesAndNewlines) }
}
