/// A protocol's row on the Warm-up or Post-workout tab: its name, the line under it, and its round tick (APEX
/// README, "Warm-up and Post-workout tabs"), and the steps a tap on its name opens in place.
public nonisolated struct ProtocolRow: Equatable, Sendable {
    public let name: String
    /// "5 exercises", "3 min". Nil when the program states neither (a finisher of "Row").
    public let line: String?
    public let isTicked: Bool
    public let steps: [ProtocolStep]
    /// Whether its steps are open under it. Never stored: a kill closes it (the demo's `pOpen`).
    public let isOpen: Bool

    /// A protocol with one step has nothing to open: the row is the step.
    public var canOpen: Bool { steps.count > 1 }
}
