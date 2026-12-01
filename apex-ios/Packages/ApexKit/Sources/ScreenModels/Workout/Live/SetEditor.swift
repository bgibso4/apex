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
    /// Its sets are sets of reps (`LiveWorkout.Entry.takesReps`): ✓ needs reps.
    let takesReps: Bool
    public var weight: Double?
    public var reps: Int?
    public var scope = Scope.thisSet
    public var mode: Mode {
        didSet { if mode == .typing { fillFields() } }
    }
    /// What the fields hold while typing, kept as typed, so "62." can become "62.5". The numbers are what they
    /// read: a field cleared or holding what is not a number holds none.
    public private(set) var weightText = ""
    public private(set) var repsText = ""

    /// The wheel's step (Ben, 2026-12-01, 10: the lead's reading).
    static let step = 2.5
    /// The heaviest weight on the wheel; a heavier one is typed.
    static let heaviest = 1000.0
    /// Reps on the wheel.
    static let repsOnWheel = 0...50

    init(_ entry: LiveWorkout.Entry, number: Int, values: SetValues) {
        exerciseID = entry.exercise.id
        self.number = number
        takesWeight = entry.exercise.takesWeight
        takesReps = entry.takesReps
        weight = values.pounds
        reps = values.reps
        // A weight not known yet has no place on the wheel to start from: it is typed (NEEDS BEN).
        mode = takesWeight && values.pounds == nil ? .typing : .wheels
        fillFields()
    }

    /// ✓ keeps only numbers: a weight where the exercise takes one, and reps where its sets are of reps.
    public var canKeep: Bool { (!takesWeight || weight != nil) && (!takesReps || reps != nil) }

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

    /// The weight field: any weight under the table's 10,000 lb. What is not one is no weight.
    public mutating func type(weight text: String) {
        weightText = text
        weight = Double(text).flatMap { (0..<10_000).contains($0) ? $0 : nil }
    }

    /// The reps field. What is not a number is no reps.
    public mutating func type(reps text: String) {
        repsText = text
        reps = Int(text).flatMap { $0 >= 0 ? $0 : nil }
    }

    private mutating func fillFields() {
        weightText = weight.map(ExerciseCard.pounds) ?? ""
        repsText = reps.map(String.init) ?? ""
    }

    /// The numbers it keeps in a set that held `values`: its weight and reps, the rest as they were.
    func applied(to values: SetValues) -> SetValues {
        var kept = values
        if takesWeight { kept.pounds = weight }
        kept.reps = reps
        return kept
    }
}
