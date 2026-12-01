/// A protocol's row on the Warm-up or Post-workout tab: its name, the line under it, and its round tick (APEX
/// README, "Warm-up and Post-workout tabs").
public nonisolated struct ProtocolRow: Equatable, Sendable {
    public let name: String
    /// "5 exercises", "3 min". Nil when the program states neither (a finisher of "Row").
    public let line: String?
    public let isTicked: Bool
}
