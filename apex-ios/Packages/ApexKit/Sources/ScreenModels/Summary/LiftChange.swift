import Training

/// A main lift from the first workout that trained it in the run to the last (turn 4): "245 → 295", "+50".
public nonisolated struct LiftChange: Equatable, Sendable, Identifiable {
    public enum Change: Equatable, Sendable {
        /// Heavier: "+50", in moss.
        case gain(String)
        /// Lighter: "−5", in grey.
        case loss(String)
        /// "Same".
        case same

        /// A change of `pounds`, in `measures`' Weight setting; in kilograms as `typed` (both sets typed in
        /// kilograms) when there is one, never the pounds back to one decimal (issue 262, 4).
        init(_ pounds: Double, typed: Double?, _ measures: Measures) {
            if pounds > 0 {
                self = .gain("+" + measures.weight(pounds, typed: typed))
            } else if pounds < 0 {
                self = .loss("−" + measures.weight(-pounds, typed: typed.map { -$0 }))
            } else {
                self = .same
            }
        }

        /// "+50", "−5", "Same".
        var words: String {
            switch self {
            case .gain(let words), .loss(let words): words
            case .same: "Same"
            }
        }
    }

    /// The lift, whose Exercise detail the row opens.
    public let exercise: Exercise
    public let start: String
    public let end: String
    public let change: Change
    /// The heaviest set of the first workout, then of the last, in pounds: what the Program review words through
    /// `Measures`.
    let startPounds: Double
    let endPounds: Double
    /// The same sets' weights as typed in kilograms (issue 262, 4): nil for one typed in pounds.
    let startKilograms: Double?
    let endKilograms: Double?

    public var name: String { exercise.name }
    public var id: String { name }

    /// The change in kilograms as typed, when both sets were typed in kilograms: nil when either was typed in
    /// pounds, and the change is the pounds'.
    var typedChange: Double? { Self.typedChange(from: startKilograms, to: endKilograms) }

    /// `to` less `from`, when both are kilograms as typed.
    static func typedChange(from start: Double?, to end: Double?) -> Double? {
        guard let start, let end else { return nil }
        return end - start
    }

    package init(
        exercise: Exercise,
        start: String,
        end: String,
        change: Change,
        startPounds: Double,
        endPounds: Double,
        startKilograms: Double? = nil,
        endKilograms: Double? = nil
    ) {
        self.exercise = exercise
        self.start = start
        self.end = end
        self.change = change
        self.startPounds = startPounds
        self.endPounds = endPounds
        self.startKilograms = startKilograms
        self.endKilograms = endKilograms
    }
}
