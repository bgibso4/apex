import Foundation
import Training

/// The set editor (APEX README, "Workout session, set editor"): a set's weight and what it produces (its reps, or
/// its meters) on wheels, or typed (123), kept for this set or the remaining sets on ✓. A value: the model keeps it
/// while the sheet is open, and the screen changes it through a binding. Nothing is written until ✓.
public nonisolated struct SetEditor: Equatable, Sendable {
    /// ✓ keeps the numbers for the set opened, or for it and every later set not logged yet: never for a logged
    /// set other than the one opened (Ben, 2026-12-01: "You're not going to want to go back and change one that
    /// you already did"; the export says All sets).
    public enum Scope: Hashable, Sendable {
        case thisSet
        case remainingSets
    }

    /// What a set produces, beside its weight: its own wheel and field.
    public enum Produces: Hashable, Sendable {
        case reps
        /// A distance, alone or carried (Ben, 2026-12-01, decision 7: 4A).
        case meters
    }

    /// ◎ the wheels, 123 the fields over the number pad.
    public enum Mode: Hashable, Sendable {
        case wheels
        case typing
    }

    public let exerciseID: Exercise.ID
    public let number: Int
    /// The exercise takes a weight: the weight wheel shows.
    public let takesWeight: Bool
    public let produces: Produces
    /// ✓ needs what it produces: its reps (`LiveWorkout.Entry.takesReps`: not a test week's heavy single), or its
    /// meters.
    private let needsAmount: Bool
    public var weight: Double?
    /// Its reps or its meters.
    public var amount: Int?
    public var scope = Scope.thisSet
    /// Opened by a tick on a set that could not be logged yet (no weight): ✓ logs the set too, as the tick meant
    /// (Ben's report from the phone, 2026-12-01: a tick that did nothing read as logging broken).
    let logsOnKeep: Bool
    public var mode: Mode {
        didSet {
            switch mode {
            case .typing: fillFields()
            case .wheels: metersAnchor = amount ?? 0
            }
        }
    }
    /// The distance the meters wheel is counted from: the one there when it opened, or the one typed before ◎.
    /// Spinning never moves it, so the wheel keeps its rows under the finger.
    private var metersAnchor: Int
    /// What the fields hold while typing, kept as typed, so "62." can become "62.5". The numbers are what they
    /// read: a field cleared or holding what is not a number holds none.
    public private(set) var weightText = ""
    public private(set) var amountText = ""

    /// The wheel's step (Ben, 2026-12-01, 10: the lead's reading).
    static let step = 2.5
    /// The heaviest weight on the wheel; a heavier one is typed.
    static let heaviest = 1000.0
    /// Reps on the wheel.
    static let repsOnWheel = 0...50
    /// How many steps of meters the wheel runs past the distance there; more is typed.
    static let metersStepsAbove = 20
    /// What a field takes, under each: a typo of a few more digits is no number, as a weight past the table's
    /// 10,000 lb is.
    static let mostReps = 1000
    static let mostMeters = 100_000

    init(_ entry: LiveWorkout.Entry, number: Int, values: SetValues, logsOnKeep: Bool = false) {
        exerciseID = entry.exercise.id
        self.number = number
        self.logsOnKeep = logsOnKeep
        takesWeight = entry.exercise.takesWeight
        if entry.takesMeters {
            produces = .meters
            needsAmount = true
            amount = values.meters
        } else {
            produces = .reps
            needsAmount = entry.takesReps
            amount = values.reps
        }
        metersAnchor = values.meters ?? 0
        weight = values.pounds
        // A weight not known yet has no place on the wheel to start from: it is typed (NEEDS BEN).
        mode = takesWeight && values.pounds == nil ? .typing : .wheels
        fillFields()
    }

    /// ✓ keeps only numbers: a weight where the exercise takes one, reps where its sets are of reps, and meters
    /// where they are distances.
    public var canKeep: Bool { (!takesWeight || weight != nil) && (!needsAmount || amount != nil) }

    /// The caption under its wheel and field: "reps", "meters".
    public var amountCaption: String {
        switch produces {
        case .reps: "reps"
        case .meters: "meters"
        }
    }

    /// "Set 1".
    public var title: String { "Set \(number)" }

    /// The weight wheel: every 2.5 lb from 0, and the weight there when it is off that grid, in its place. Never
    /// rounded onto the grid.
    public var weights: [Double] {
        let grid = stride(from: 0, through: Self.heaviest, by: Self.step).map(\.self)
        guard let weight, !grid.contains(weight) else { return grid }
        return (grid + [weight]).sorted()
    }

    /// What it produces on its wheel. Reps: 0 to 50, with the reps there when they are past its end. Meters:
    /// counted from the distance there by its step, never rounded onto a grid, from the lowest such distance
    /// to `metersStepsAbove` steps past it (4A).
    public var amounts: [Int] {
        switch produces {
        case .reps:
            let wheel = Array(Self.repsOnWheel)
            guard let amount, !wheel.contains(amount) else { return wheel }
            return (wheel + [amount]).sorted()
        case .meters:
            let step = Self.metersStep(from: metersAnchor)
            let wheel = Array(
                stride(from: metersAnchor % step, through: metersAnchor + Self.metersStepsAbove * step, by: step))
            guard let amount, !wheel.contains(amount) else { return wheel }
            return (wheel + [amount]).sorted()
        }
    }

    /// The meters wheel's step, by the size of the distance there (Ben's examples, 2026-12-01: 250 m by 50, 80 m
    /// by 10): under 100 m by 10, under 1000 m by 50, else by 100.
    public static func metersStep(from meters: Int) -> Int {
        switch meters {
        case ..<100: 10
        case ..<1000: 50
        default: 100
        }
    }

    /// The weight field: any weight under the table's 10,000 lb. What is not one is no weight.
    public mutating func type(weight text: String) {
        weightText = text
        weight = Double(text).flatMap { (0..<10_000).contains($0) ? $0 : nil }
    }

    /// The reps or meters field. What is not a number is none.
    public mutating func type(amount text: String) {
        amountText = text
        let most = produces == .meters ? Self.mostMeters : Self.mostReps
        amount = Int(text).flatMap { (0..<most).contains($0) ? $0 : nil }
    }

    private mutating func fillFields() {
        weightText = weight.map(ExerciseCard.pounds) ?? ""
        amountText = amount.map(String.init) ?? ""
    }

    /// The numbers it keeps in a set that held `values`: its weight and what it produces, the rest as they were.
    func applied(to values: SetValues) -> SetValues {
        var kept = values
        if takesWeight { kept.pounds = weight }
        switch produces {
        case .reps: kept.reps = amount
        case .meters: kept.meters = amount
        }
        return kept
    }

    /// Whether ✓ keeps it in `row`: the set opened, and with Remaining sets every later one not logged.
    func keeps(_ row: LiveWorkout.Row) -> Bool {
        row.number == number || (scope == .remainingSets && row.number > number && !row.isLogged)
    }
}
