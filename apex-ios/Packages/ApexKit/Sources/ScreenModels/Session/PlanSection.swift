/// One list of a session laid out: Warm-up, Exercises or Post-workout, as one card of rows under its label.
/// Design: APEX README, Workout tab, session preview ("warm-up, exercises and post-workout are each one card of
/// rows. A superset stays inside the Exercises card and never splits it").
public nonisolated struct PlanSection: Hashable, Identifiable, Sendable {
    /// A run of rows in the card: plain ones, or a superset's under its label and joined by a line.
    public enum Group: Hashable, Sendable {
        case rows([PlanRow])
        /// `rounds` is "3 rounds", and each row's amount is then one round's. Nil when the members' sets differ:
        /// each row then keeps its own.
        case superset(rounds: String?, rows: [PlanRow])
    }

    /// "Warm-up", "Exercises", "Post-workout".
    public let title: String
    /// At the label's right: "about 12 min" on the warm-up.
    public let note: String?
    public let groups: [Group]

    public var id: String { title }

    package init(title: String, note: String? = nil, groups: [Group]) {
        self.title = title
        self.note = note
        self.groups = groups
    }
}
