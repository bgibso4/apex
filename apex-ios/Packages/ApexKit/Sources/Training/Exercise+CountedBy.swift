extension Exercise {
    /// How a set of it is counted: what it starts with when added to a workout (the catalogue page, 2026-12-22,
    /// "Properties"). A program's plan can still ask for something else for its planned sets (a run planned as time).
    public enum CountedBy: Hashable, Sendable {
        /// Reps, with or without a weight.
        case reps
        /// A time. `clock` is how the card's clock runs it and the step its time moves by; nil for a time that is
        /// not clocked, a planned time and a tick: the Easy Run's exception until its redesign (the run-logging
        /// decision, 2026-12-03).
        case time(clock: Timing?)
        /// A distance, alone or carried.
        case distance
        /// A round, ticked (the Core Circuit).
        case round
    }

    /// Its timed sets run on the card's clock (▶, ■), with this step: nil unless it is counted by a clocked time.
    public var timing: Timing? {
        if case .time(let clock) = countedBy { clock } else { nil }
    }
}
