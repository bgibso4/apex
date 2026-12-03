import Foundation
import GRDB
import Training

/// The `workout_change` table (migration `v17`): the exercises swapped in for planned ones and those added to the
/// workout in progress. Read with the workout (`WorkoutRecord.changes`).
extension Store {
    /// Swap: `exerciseID` stands in for the planned `planned`, and takes its place in the order Ben chose in the same
    /// write. Refused for an exercise already in the workout as a change. With no workout in progress it throws.
    public func swap(_ planned: Exercise.ID, for exerciseID: Exercise.ID) throws {
        let changed = Stored.instant(now())
        try write { database in
            let workoutID = try Self.openWorkoutID(in: database)
            try Self.refuseStoodInFor(exerciseID, in: workoutID, database)
            try database.execute(
                sql: """
                    INSERT INTO workout_change (id, workout_id, exercise_id, replaces, created_at, updated_at)
                    VALUES (?, ?, ?, ?, ?, ?)
                    """,
                arguments: [Stored.id(UUID()), workoutID, exerciseID, planned, changed, changed])
            try Self.renameSlot(planned, to: exerciseID, of: workoutID, at: changed, in: database)
        }
    }

    /// Undo swap: the planned `planned` is done again, back in its place in the order. Nothing to undo changes
    /// nothing. With no workout in progress it throws.
    public func undoSwap(of planned: Exercise.ID) throws {
        let changed = Stored.instant(now())
        try write { database in
            let workoutID = try Self.openWorkoutID(in: database)
            guard
                let exerciseID = try String.fetchOne(
                    database,
                    sql: "SELECT exercise_id FROM workout_change WHERE workout_id = ? AND replaces = ?",
                    arguments: [workoutID, planned])
            else { return }
            try database.execute(
                sql: "DELETE FROM workout_change WHERE workout_id = ? AND replaces = ?",
                arguments: [workoutID, planned])
            try Self.renameSlot(exerciseID, to: planned, of: workoutID, at: changed, in: database)
        }
    }

    /// Add exercise's ✓: `exerciseID` joins the workout, and `order`, when given, is kept as its slots' order in the
    /// same write (Next). Refused for an exercise already added or swapped in. With no workout in progress it throws.
    public func addToWorkout(_ exerciseID: Exercise.ID, order: [Exercise.ID]?) throws {
        let changed = Stored.instant(now())
        try write { database in
            let workoutID = try Self.openWorkoutID(in: database)
            try Self.refuseStoodInFor(exerciseID, in: workoutID, database)
            try database.execute(
                sql: """
                    INSERT INTO workout_change (id, workout_id, exercise_id, replaces, created_at, updated_at)
                    VALUES (?, ?, ?, NULL, ?, ?)
                    """,
                arguments: [Stored.id(UUID()), workoutID, exerciseID, changed, changed])
            if let order { try Self.keepOrder(order, of: workoutID, at: changed, in: database) }
        }
    }

    /// The changes of the workouts `condition` picks (a statement on `workout_id`), by workout id, each workout's by
    /// when they were made, then id; an exercise Ben made comes with its change. Two statements, however many
    /// workouts: the workout in progress, and History's every finished workout.
    static func changes(
        ofWorkouts condition: String, arguments: StatementArguments = [], in database: Database
    ) throws -> [String: [WorkoutChange]] {
        let made = Dictionary(
            uniqueKeysWithValues: try addedExercises(
                in: database,
                where: "id IN (SELECT exercise_id FROM workout_change WHERE \(condition))",
                arguments: arguments
            ).map { ($0.id, $0) })
        var changes: [String: [WorkoutChange]] = [:]
        for row in try Row.fetchAll(
            database,
            sql: """
                SELECT workout_id, exercise_id, replaces FROM workout_change WHERE \(condition)
                ORDER BY created_at, id
                """,
            arguments: arguments)
        {
            changes[row["workout_id"], default: []].append(
                WorkoutChange(
                    exerciseID: row["exercise_id"], replaces: row["replaces"], stored: made[row["exercise_id"]]))
        }
        return changes
    }

    static func changes(ofWorkout id: String, in database: Database) throws -> [WorkoutChange] {
        try changes(ofWorkouts: "workout_id = ?", arguments: [id], in: database)[id] ?? []
    }

    /// An exercise a swap stood in for is in the workout still (Undo swap brings it back): refused, as the unique
    /// index refuses one already swapped in or added.
    private static func refuseStoodInFor(_ exerciseID: Exercise.ID, in workoutID: String, _ database: Database) throws {
        let stoodInFor = try Bool.fetchOne(
            database,
            sql: "SELECT EXISTS (SELECT 1 FROM workout_change WHERE workout_id = ? AND replaces = ?)",
            arguments: [workoutID, exerciseID])
        if stoodInFor == true { throw StoreError.alreadyInWorkout(exerciseID) }
    }

    /// A slot known by its first exercise takes the name of the one that now stands first in it.
    private static func renameSlot(
        _ slotID: Exercise.ID, to newID: Exercise.ID, of workoutID: String, at changed: String, in database: Database
    ) throws {
        try database.execute(
            sql: """
                UPDATE workout_order SET slot_id = ?, updated_at = MAX(?, created_at)
                WHERE workout_id = ? AND slot_id = ?
                """,
            arguments: [newID, changed, workoutID, slotID])
    }
}
