import Foundation
import GRDB
import Training

/// Edit sets' ✓ (plan 2026-12-03-edit-sets): each exercise's count in `workout_exercise.sets` (migration after
/// `v21`), its removed sets' rows gone, the rows after them moved down, and its added sets written not logged, all
/// in one transaction, so a kill finds the workout as it was before or as it was kept, never between.
extension Store {
    public func editSets(_ edits: [SetsEdit]) throws {
        let changed = Stored.instant(now())
        try write { database in
            guard
                let workoutID = try String.fetchOne(database, sql: "SELECT id FROM workout WHERE finished_at IS NULL")
            else { throw StoreError.noWorkout }
            for edit in edits {
                try Self.remove(edit, of: workoutID, changed: changed, in: database)
                try Self.add(edit, to: workoutID, changed: changed, in: database)
                try database.execute(
                    sql: """
                        INSERT INTO workout_exercise (id, workout_id, exercise_id, sets, created_at, updated_at)
                        VALUES (?, ?, ?, ?, ?, ?)
                        ON CONFLICT (workout_id, exercise_id) DO UPDATE SET
                            sets = excluded.sets, updated_at = MAX(excluded.updated_at, created_at)
                        """,
                    arguments: [Stored.id(UUID()), workoutID, edit.exerciseID, edit.count, changed, changed])
                // Its sets changed, so the progression prompt asks again, as after a set logged.
                try Self.forgetAnswer(of: edit.exerciseID, in: database)
            }
        }
    }

    /// The removed sets' rows go, then every row after one moves down by the removed sets before it, its timer with
    /// it. Lowest first: a row's new place is always free by the time it moves (`workout_set_place`).
    private static func remove(_ edit: SetsEdit, of workoutID: String, changed: String, in database: Database) throws {
        guard !edit.removed.isEmpty else { return }
        let removed = Array(edit.removed)
        for table in ["workout_set", "workout_timer"] {
            try database.execute(
                sql: """
                    DELETE FROM \(table) WHERE workout_id = ? AND exercise_id = ?
                        AND set_number IN (\(databaseQuestionMarks(count: removed.count)))
                    """,
                arguments: StatementArguments(
                    [workoutID, edit.exerciseID] + removed.map { $0 as any DatabaseValueConvertible }))
        }
        let numbers = try Int.fetchAll(
            database,
            sql: "SELECT set_number FROM workout_set WHERE workout_id = ? AND exercise_id = ? ORDER BY set_number",
            arguments: [workoutID, edit.exerciseID])
        for number in numbers {
            let below = removed.count { $0 < number }
            guard below > 0 else { continue }
            try database.execute(
                sql: """
                    UPDATE workout_set SET set_number = ?, updated_at = MAX(?, created_at)
                    WHERE workout_id = ? AND exercise_id = ? AND set_number = ?
                    """,
                arguments: [number - below, changed, workoutID, edit.exerciseID, number])
        }
        if let running = try Int.fetchOne(
            database,
            sql: "SELECT set_number FROM workout_timer WHERE workout_id = ? AND exercise_id = ?",
            arguments: [workoutID, edit.exerciseID])
        {
            try database.execute(
                sql: "UPDATE workout_timer SET set_number = ?, updated_at = MAX(?, created_at) WHERE workout_id = ?",
                arguments: [running - removed.count { $0 < running }, changed, workoutID])
        }
    }

    /// Each added set is a row not logged, numbered after every set kept.
    private static func add(_ edit: SetsEdit, to workoutID: String, changed: String, in database: Database) throws {
        let first = edit.count - edit.added.count + 1
        for (offset, values) in edit.added.enumerated() {
            try database.execute(
                sql: """
                    INSERT INTO workout_set (id, workout_id, exercise_id, set_number, pounds, reps, seconds, meters,
                        created_at, updated_at)
                    VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                    ON CONFLICT (workout_id, exercise_id, set_number) DO UPDATE SET
                        pounds = excluded.pounds, reps = excluded.reps, seconds = excluded.seconds,
                        meters = excluded.meters, logged_at = NULL, logged_zone = NULL, rest_skipped = 0,
                        updated_at = MAX(excluded.updated_at, created_at)
                    """,
                arguments: [
                    Stored.id(UUID()), workoutID, edit.exerciseID, first + offset, values.pounds, values.reps,
                    values.seconds, values.meters, changed, changed,
                ])
        }
    }
}
