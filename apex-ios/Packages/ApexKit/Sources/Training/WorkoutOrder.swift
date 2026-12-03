/// The order Ben chose for a workout's slots in Reorder (live demo, `reDone`; workout-decisions turn 416, Locked).
enum WorkoutOrder {
    /// A slot is known by its first exercise: a superset by its first member. What `workout_order` stores.
    static func slotID(of members: [Exercise.ID]) -> Exercise.ID { members[0] }

    /// `slots` in the places `order` names, then any it does not name in their own order. An id in `order` that no
    /// slot has is passed over.
    static func arranged<Slot>(_ slots: [Slot], by order: [Exercise.ID], id: (Slot) -> Exercise.ID) -> [Slot] {
        let place = Dictionary(order.enumerated().map { ($1, $0) }, uniquingKeysWith: { first, _ in first })
        func key(_ offset: Int, _ slot: Slot) -> (Int, Int) { (place[id(slot)] ?? order.count + offset, offset) }
        return slots.enumerated().sorted { key($0.offset, $0.element) < key($1.offset, $1.element) }.map(\.element)
    }
}

extension ExerciseSlot where Member == PlannedExercise {
    /// Its id in the order (`WorkoutOrder.slotID`).
    var id: Exercise.ID { WorkoutOrder.slotID(of: members.map(\.exercise.id)) }
}
