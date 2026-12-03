import Foundation
import Training

/// One of a set's numbers, as Edit session's field for it reads and writes it (session-decisions, turn 9: "tap a
/// number, the number pad"). Pounds as entered and never rounded; an empty field clears the number; text that is
/// not a number changes nothing.
public nonisolated enum SetField: Equatable, Sendable {
    case pounds, reps, seconds, meters

    /// The field's name in the keyboard's bar ("Set 2 · Reps").
    public var name: String {
        switch self {
        case .pounds: "Weight"
        case .reps: "Reps"
        case .seconds: "Time"
        case .meters: "Distance"
        }
    }

    /// "162.5", "8"; empty when the set has no such number.
    public func text(of values: SetValues) -> String {
        switch self {
        case .pounds: values.pounds.map(ExerciseCard.pounds) ?? ""
        case .reps: values.reps.map(String.init) ?? ""
        case .seconds: values.seconds.map(String.init) ?? ""
        case .meters: values.meters.map(String.init) ?? ""
        }
    }

    /// The field's text written into the set's numbers.
    public func write(_ text: String, to values: inout SetValues) {
        let text = text.trimmingCharacters(in: .whitespaces)
        switch self {
        case .pounds:
            // Under 10,000 lb, as the set editor and the table take it.
            if let pounds = Self.number(text, as: Double.self), pounds.map({ (0..<10_000).contains($0) }) ?? true {
                values.pounds = pounds
            }
        case .reps: if let reps = Self.number(text, as: Int.self) { values.reps = reps }
        case .seconds: if let seconds = Self.number(text, as: Int.self) { values.seconds = seconds }
        case .meters: if let meters = Self.number(text, as: Int.self) { values.meters = meters }
        }
    }

    /// `.some(nil)` for an empty field, which clears the number; nil for text that is not a number.
    private static func number<Number: LosslessStringConvertible>(_ text: String, as _: Number.Type) -> Number?? {
        text.isEmpty ? .some(nil) : Number(text).map { .some($0) }
    }
}
