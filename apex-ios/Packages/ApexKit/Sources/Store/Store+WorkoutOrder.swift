import Foundation
import GRDB
import Training

/// The `workout_order` table: the order Ben chose for a workout's slots in Reorder. Read with the workout.
extension Store {
    /// Reorder's ✓: the workout in progress takes `slotIDs` as its order, each slot's place changed in place or made,
    /// and a slot the order no longer names removed. With no workout in progress it throws.
    public func reorder(_ slotIDs: [Exercise.ID]) throws {
        let changed = Stored.instant(now())
        try write { database in
            guard
                let workoutID = try String.fetchOne(database, sql: "SELECT id FROM workout WHERE finished_at IS NULL")
            else { throw StoreError.noWorkout }
            try Self.keepOrder(slotIDs, of: workoutID, at: changed, in: database)
        }
    }

    /// Keeps `slotIDs` as the order of the workout `workoutID`: each slot's place changed in place or made, a slot
    /// the order no longer names removed. Reorder's ✓, and Add exercise's in the write that adds.
    static func keepOrder(
        _ slotIDs: [Exercise.ID], of workoutID: String, at changed: String, in database: Database
    ) throws {
        try database.execute(
            sql: """
                DELETE FROM workout_order WHERE workout_id = ?
                    AND slot_id NOT IN (\(databaseQuestionMarks(count: slotIDs.count)))
                """,
            arguments: StatementArguments([workoutID] + slotIDs))
        for (position, slotID) in slotIDs.enumerated() {
            try database.execute(
                sql: """
                    UPDATE workout_order SET position = ?, updated_at = MAX(?, created_at)
                    WHERE workout_id = ? AND slot_id = ? AND position <> ?
                    """,
                arguments: [position, changed, workoutID, slotID, position])
            try database.execute(
                sql: """
                    INSERT INTO workout_order (id, workout_id, slot_id, position, created_at, updated_at)
                    SELECT ?, ?, ?, ?, ?, ?
                    WHERE NOT EXISTS (SELECT 1 FROM workout_order WHERE workout_id = ? AND slot_id = ?)
                    """,
                arguments: [Stored.id(UUID()), workoutID, slotID, position, changed, changed, workoutID, slotID])
        }
    }

    /// The workout's slots in the order chosen, by place, then by id so two rows in one place read the same each
    /// time. Empty when none was chosen.
    static func order(ofWorkout id: String, in database: Database) throws -> [Exercise.ID] {
        try String.fetchAll(
            database,
            sql: "SELECT slot_id FROM workout_order WHERE workout_id = ? ORDER BY position, slot_id",
            arguments: [id]
        )
    }
}
