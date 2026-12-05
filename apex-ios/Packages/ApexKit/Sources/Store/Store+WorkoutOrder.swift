import Foundation
import GRDB
import Training

/// The `workout_order` table: the order Ben chose for a workout's slots in Reorder. Read with the workout.
extension Store {
    /// Reorder's ✓: the workout in progress takes `slotIDs` as its order, each slot's place changed in place or made,
    /// and a slot the order no longer names removed; each of `removing`, an exercise Ben added that the bin took, leaves
    /// the workout in the same write. With no workout in progress it throws.
    public func reorder(_ slotIDs: [Exercise.ID], removing: [Exercise.ID] = []) throws {
        let changed = Stored.instant(now())
        try write { database in
            let workoutID = try Self.openWorkoutID(in: database)
            for exerciseID in removing {
                try database.execute(
                    sql: "DELETE FROM workout_change WHERE workout_id = ? AND exercise_id = ? AND replaces IS NULL",
                    arguments: [workoutID, exerciseID])
                try Self.forgetWritten(of: exerciseID, in: workoutID, database)
            }
            try Self.keepOrder(slotIDs, of: workoutID, at: changed, in: database)
        }
    }

    /// The id of the workout in progress. With none it throws.
    static func openWorkoutID(in database: Database) throws -> String {
        guard let id = try String.fetchOne(database, sql: "SELECT id FROM workout WHERE finished_at IS NULL")
        else { throw StoreError.noWorkout }
        return id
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
