import Training

/// The skip sheet, Finish workout's question while an exercise has nothing logged: the count as its title, a row
/// for each such exercise with its reason, and the demo's link that gives the reason picked last to every row
/// without one. Design: APEX README, "Workout session, skip sheet"; the live demo's `skipTitle`, `skipRows`,
/// `skipOffer` (design/export/app/live.dc.html).
public struct SkipSheet: Equatable, Sendable {
    /// An exercise with nothing logged, and why, if Ben said.
    public struct Row: Equatable, Sendable, Identifiable {
        public let id: Exercise.ID
        public let name: String
        public let reason: SkipReason?

        /// What its pill says: the reason, or Add reason until one is picked.
        public var pill: String { reason?.title ?? "Add reason" }
    }

    /// In the session's order.
    public let rows: [Row]
    /// "Use Machine busy for the rest", or "for both" with two rows and one given: while a row has a reason and
    /// another has none. Nil otherwise.
    public let offer: String?

    /// "5 exercises not logged".
    public var title: String { rows.count == 1 ? "1 exercise not logged" : "\(rows.count) exercises not logged" }

    /// Of `workout`, with the reasons `record` holds and `last`, the reason picked last.
    init(_ workout: LiveWorkout, reasons: [Exercise.ID: SkipReason], last: SkipReason?) {
        rows = workout.exercises.filter { !$0.isStarted }.map {
            Row(id: $0.exercise.id, name: $0.exercise.name, reason: reasons[$0.exercise.id])
        }
        let given = rows.filter { $0.reason != nil }.count
        let open = rows.count - given
        offer = last.flatMap { last in
            guard given > 0, open > 0 else { return nil }
            return "Use \(last.title) for " + (given == 1 && open == 1 ? "both" : "the rest")
        }
    }
}
