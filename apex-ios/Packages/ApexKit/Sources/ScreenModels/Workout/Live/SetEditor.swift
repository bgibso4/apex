import Foundation
import Training

/// The set editor (APEX README, "Workout session, set editor"): a set's weight and reps on two wheels, or typed
/// (123), kept for this set or all sets on ✓. A value: the model keeps it while the sheet is open, and the screen
/// changes it through a binding. Nothing is written until ✓.
public nonisolated struct SetEditor: Equatable, Sendable {
    /// ✓ keeps the numbers for the set opened, or for every set of the exercise.
    public enum Scope: Hashable, Sendable {
        case thisSet
        case allSets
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
    public var weight: Double?
    public var reps: Int?
    public var scope = Scope.thisSet
    public var mode: Mode {
        didSet { if mode == .typing { weightText = weight.map(ExerciseCard.pounds) ?? "" } }
    }
    /// What the weight field holds while typing: kept as typed, so "62." can become "62.5".
    public private(set) var weightText = ""

    /// The wheel's step (Ben, 2026-12-01, 10: the lead's reading).
    static let step = 2.5
    /// The heaviest weight on the wheel; a heavier one is typed.
    static let heaviest = 1000.0
    /// Reps on the wheel.
    static let repsOnWheel = 0...50

    init(exerciseID: Exercise.ID, number: Int, takesWeight: Bool, values: SetValues) {
        self.exerciseID = exerciseID
        self.number = number
        self.takesWeight = takesWeight
        weight = values.pounds
        reps = values.reps
        // A weight not known yet has no place on the wheel to start from: it is typed (NEEDS BEN).
        mode = takesWeight && values.pounds == nil ? .typing : .wheels
        weightText = weight.map(ExerciseCard.pounds) ?? ""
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

    /// The reps wheel, with the reps there when they are past its end.
    public var repsChoices: [Int] {
        let wheel = Array(Self.repsOnWheel)
        guard let reps, !wheel.contains(reps) else { return wheel }
        return (wheel + [reps]).sorted()
    }

    /// The weight field: any weight. What is not one leaves the weight as it was.
    public mutating func type(weight text: String) {
        weightText = text
        if let typed = Double(text), typed >= 0, typed < 10_000 { weight = typed }
    }

    /// The reps field. What is not a number leaves the reps as they were.
    public mutating func type(reps text: String) {
        if let typed = Int(text), typed >= 0 { reps = typed }
    }

    /// The numbers it keeps in a set that held `values`: its weight and reps, the rest as they were.
    func applied(to values: SetValues) -> SetValues {
        var kept = values
        if takesWeight { kept.pounds = weight }
        kept.reps = reps
        return kept
    }
}
