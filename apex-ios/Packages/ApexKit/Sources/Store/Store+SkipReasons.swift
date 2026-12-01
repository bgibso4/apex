import Foundation
import GRDB
import Training

/// The `workout_skip_reason` table: why Ben skipped an exercise of a workout, as he picks it on the skip sheet.
/// Written to the workout in progress; read with it.
extension Store {
    /// One row an exercise a workout: given again, it is changed in place; nil takes it away. One transaction for
    /// every exercise given. With no workout in progress nothing is written, and it throws. Any exercise id is taken,
    /// one with a set logged too: whether it was skipped is read from its sets (`WorkoutSummary.skipped`).
    public func skip(_ exerciseIDs: [Exercise.ID], because reason: SkipReason?) throws {
        let made = Stored.instant(now())
        try write { database in
            guard
                let workoutID = try String.fetchOne(database, sql: "SELECT id FROM workout WHERE finished_at IS NULL")
            else { throw StoreError.noWorkout }
            for exerciseID in exerciseIDs {
                guard let reason else {
                    try database.execute(
                        sql: "DELETE FROM workout_skip_reason WHERE workout_id = ? AND exercise_id = ?",
                        arguments: [workoutID, exerciseID])
                    continue
                }
                try database.execute(
                    sql: """
                        INSERT INTO workout_skip_reason (id, workout_id, exercise_id, reason, created_at, updated_at)
                        VALUES (?, ?, ?, ?, ?, ?)
                        ON CONFLICT (workout_id, exercise_id) DO UPDATE SET
                            reason = excluded.reason, updated_at = MAX(excluded.updated_at, created_at)
                        """,
                    arguments: [Stored.id(UUID()), workoutID, exerciseID, reason.rawValue, made, made]
                )
            }
        }
    }

    /// Removes the reason for `exerciseID` in the workout in progress, in the caller's transaction: a set of it was
    /// logged, so it is no longer skipped.
    static func forgetSkipReason(of exerciseID: Exercise.ID, in database: Database) throws {
        try database.execute(
            sql: """
                DELETE FROM workout_skip_reason
                WHERE workout_id = (SELECT id FROM workout WHERE finished_at IS NULL) AND exercise_id = ?
                """,
            arguments: [exerciseID])
    }

    static func skipReasons(ofWorkout id: String, in database: Database) throws -> [Exercise.ID: SkipReason] {
        let rows = try Row.fetchAll(
            database, sql: "SELECT exercise_id, reason FROM workout_skip_reason WHERE workout_id = ?", arguments: [id])
        return Dictionary(
            uniqueKeysWithValues: try rows.map { row in
                let text: String = row["reason"]
                guard let reason = SkipReason(rawValue: text) else { throw StoreError.notASkipReason(text) }
                return (row["exercise_id"], reason)
            })
    }
}
