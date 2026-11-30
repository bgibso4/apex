/// One row of a session laid out: a name, its amount at the right and, under the amount, what the program says of
/// how hard. Design: workout-decisions, Locked 2026-11-21 ("A row is a name with its amount on the right") and
/// turn 9b (the RPE cap, and a percentage where the program uses one).
public nonisolated struct PlanRow: Hashable, Sendable {
    public let name: String
    /// "4 × 8", "4 × 8 · 260 lb", "30 min", "3 × 60 m"; "8" or "30 sec" for one round of a superset; a protocol's
    /// "3 min", "8 exercises", "Pick 3 to 5".
    public let amount: String
    /// "75% · RPE ≤ 7" for a main lift, "RPE ≤ 8" for an accessory. Nil when the program states neither.
    public let note: String?

    package init(name: String, amount: String, note: String? = nil) {
        self.name = name
        self.amount = amount
        self.note = note
    }
}
