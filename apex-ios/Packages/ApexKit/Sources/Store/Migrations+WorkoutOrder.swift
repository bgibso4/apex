extension Migrations {
    /// The order Ben chose for a workout's slots in Reorder (live demo, workout-decisions turn 416): a place for each
    /// slot, known by its first exercise (a superset by its first member), so the order survives a kill. What he
    /// chose, never what follows from it: a workout with no rows keeps its session's order. One place a slot a
    /// workout (`workout_order_one`, the index on `workout_id` too), changed in place; Discard and Delete remove them
    /// with the workout.
    static let workoutOrderV15 = """
        CREATE TABLE workout_order (
            id TEXT PRIMARY KEY NOT NULL CHECK (id GLOB '\(Stored.idShape)'),
            workout_id TEXT NOT NULL REFERENCES workout (id),
            slot_id TEXT NOT NULL CHECK (slot_id <> '' AND slot_id NOT GLOB '\(Stored.notSlugShape)'),
            position INTEGER NOT NULL CHECK (position >= 0),
            created_at TEXT NOT NULL CHECK (created_at GLOB '\(Stored.instantShape)'),
            updated_at TEXT NOT NULL CHECK (updated_at GLOB '\(Stored.instantShape)'),
            CHECK (updated_at >= created_at)
        ) STRICT;
        CREATE UNIQUE INDEX workout_order_one ON workout_order (workout_id, slot_id);
        """
}
