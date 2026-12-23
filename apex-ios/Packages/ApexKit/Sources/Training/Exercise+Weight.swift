extension Exercise {
    /// What weight a set of it takes (the catalogue page, 2026-12-22, "Properties"): written for a built-in, never
    /// guessed from its equipment.
    public enum Weight: Hashable, Sendable {
        /// None: bodyweight work, or a time or a distance alone; its load column is empty.
        case none
        /// The weight is all of it: a bar, a dumbbell, a machine's stack.
        case whole
        /// The weight is added to the body (Ben, 2026-12-05, issue 375: "Added weight, +29 lb"). Stored as the
        /// plate alone, as any weight is; only how a plan or a record writes it differs ("+29 lb").
        case added
    }

    /// A set of it is done with a weight, which the live workout asks for before its first set is logged.
    public var takesWeight: Bool { weight != .none }
}
