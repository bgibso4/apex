import Foundation

/// A number of Workout complete's earned card: its value in parts, the numbers large and the units small ("1 h 23 m",
/// "21 / 21"), over its label. Design: the live demo's `sumT1`, `sumU1` (design/export/app/live.dc.html).
public nonisolated struct SummaryStat: Equatable, Sendable {
    public enum Part: Equatable, Sendable {
        case number(String)
        case unit(String)
    }

    public let parts: [Part]
    public let label: String

    public init(_ parts: [Part], label: String) {
        self.parts = parts
        self.label = label
    }

    /// Time: "54 min", "1 h 23 m". One spelling wherever a finished workout's length is said (segment 7's plan,
    /// rule taken 6).
    static func time(minutes: Int) -> Self {
        let (hours, minutes) = minutes.quotientAndRemainder(dividingBy: 60)
        let parts: [Part] =
            hours > 0
            ? [.number("\(hours)"), .unit(" h "), .number("\(minutes)"), .unit(" m")]
            : [.number("\(minutes)"), .unit(" min")]
        return Self(parts, label: "Time")
    }

    /// An average RPE: "8.0". One spelling wherever one is said (Workout complete, the Program summary).
    static func rpe(_ value: Double) -> String {
        value.formatted(.number.precision(.fractionLength(1)).locale(.english))
    }

    /// Its value as one line of text: "54 min", "1 h 23 m". The check-in's context line says a workout's length so.
    public var text: String {
        parts.map {
            switch $0 {
            case .number(let text), .unit(let text): text
            }
        }
        .joined()
    }
}
