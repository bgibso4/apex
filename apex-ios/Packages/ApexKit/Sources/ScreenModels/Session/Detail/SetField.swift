import Foundation
import Training

/// One of a set's numbers, as Edit session's field for it reads and writes it (session-decisions, turn 9: "tap a
/// number, the number pad"). A weight in the Weight setting's unit, as entered and never rounded, and kept as typed
/// (issue 262, 4); an empty field clears the number; text that is not a number changes nothing.
public nonisolated enum SetField: Equatable, Sendable {
    case weight(Measures)
    case reps, seconds, meters

    /// The field's name in the keyboard's bar ("Set 2 · Reps").
    public var name: String {
        switch self {
        case .weight: "Weight"
        case .reps: "Reps"
        case .seconds: "Time"
        case .meters: "Distance"
        }
    }

    /// Typed with a decimal point: a weight.
    public var isDecimal: Bool { if case .weight = self { true } else { false } }

    /// "162.5", "101.25", "8"; empty when the set has no such number.
    public func text(of values: SetValues) -> String {
        switch self {
        case .weight(let measures): measures.shownWeight(of: values).map(measures.typedWeight) ?? ""
        case .reps: values.reps.map(String.init) ?? ""
        case .seconds: values.seconds.map(String.init) ?? ""
        case .meters: values.meters.map(String.init) ?? ""
        }
    }

    /// The field's text written into the set's numbers.
    public func write(_ text: String, to values: inout SetValues) {
        let text = text.trimmingCharacters(in: .whitespaces)
        switch self {
        case .weight(let measures):
            // Under 10,000 lb, as the set editor and the table take it.
            if let weight = Self.number(text, as: Double.self),
                weight.map({ $0 >= 0 && measures.pounds(ofWeight: $0) < 10_000 }) ?? true
            {
                values = measures.holding(weight, in: values)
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
