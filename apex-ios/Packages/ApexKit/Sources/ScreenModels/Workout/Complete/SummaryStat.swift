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
}
