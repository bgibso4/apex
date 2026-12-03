extension LiveWorkout {
    /// One place in the workout's order: an exercise on its own, or a superset, which moves whole (Reorder).
    public struct Slot: Equatable, Sendable {
        /// Its first exercise's id: what the stored order names (`WorkoutRecord.order`).
        public var id: Exercise.ID { WorkoutOrder.slotID(of: members) }
        /// Its exercises' ids, a superset's in their order.
        public let members: [Exercise.ID]
        /// The place in the session of the superset it is. Nil on its own.
        public let superset: Int?
        /// Every set of every member logged: Reorder's Done, which keeps its place.
        public let isFinished: Bool
    }

    /// The workout's slots in its order.
    public var slots: [Slot] {
        var slots: [(entries: [Entry], superset: Int?)] = []
        for entry in exercises {
            if let place = entry.superset, slots.last?.superset == place {
                slots[slots.count - 1].entries.append(entry)
            } else {
                slots.append(([entry], entry.superset))
            }
        }
        return slots.map {
            Slot(
                members: $0.entries.map(\.exercise.id),
                superset: $0.superset,
                isFinished: $0.entries.allSatisfy(\.isFinished)
            )
        }
    }

    /// The order Reorder's ✓ keeps (the live demo's `reDone`): the finished slots keep their places, and
    /// `remaining`, the slots not finished in the order Ben dragged them to, fill the others. A slot finished since
    /// the sheet opened (a set time run out under it) keeps its place and drops out of `remaining`; one `remaining`
    /// does not name comes after the rest, so the order dragged is never thrown away.
    public func order(remaining: [Exercise.ID]) -> [Exercise.ID] {
        let slots = slots
        let unfinished = slots.filter { !$0.isFinished }.map(\.id)
        var queue = (remaining.filter(unfinished.contains) + unfinished.filter { !remaining.contains($0) })[...]
        return slots.map { $0.isFinished ? $0.id : queue.removeFirst() }
    }
}
