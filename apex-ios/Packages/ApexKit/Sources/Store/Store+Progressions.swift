import Foundation
import GRDB
import Training

/// The `workout_progression` table: what Ben answered to an exercise's progression prompt in a workout. Written
/// to the workout in progress; read with it, and with an exercise's last time as the weight or time he took. A
/// weight is in `pounds`, a set time in `seconds` (migration `v25`), one or the other.
extension Store {
    /// One row an exercise a workout: answered again, it is changed in place; nil (Undo) removes it. With no
    /// workout in progress nothing is written, and it throws.
    public func answer(exerciseID: Exercise.ID, _ answer: ProgressionAnswer?) throws {
        let made = Stored.instant(now())
        try write { database in
            guard
                let workoutID = try String.fetchOne(database, sql: "SELECT id FROM workout WHERE finished_at IS NULL")
            else { throw StoreError.noWorkout }
            guard let answer else {
                try database.execute(
                    sql: "DELETE FROM workout_progression WHERE workout_id = ? AND exercise_id = ?",
                    arguments: [workoutID, exerciseID])
                return
            }
            try database.execute(
                sql: """
                    INSERT INTO workout_progression (id, workout_id, exercise_id, direction, pounds, seconds, taken,
                        created_at, updated_at)
                    VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
                    ON CONFLICT (workout_id, exercise_id) DO UPDATE SET
                        direction = excluded.direction, pounds = excluded.pounds, seconds = excluded.seconds,
                        taken = excluded.taken, updated_at = MAX(excluded.updated_at, created_at)
                    """,
                arguments: [
                    Stored.id(UUID()), workoutID, exerciseID, answer.offer.direction.rawValue,
                    answer.offer.target.pounds, answer.offer.target.seconds, answer.taken ? 1 : 0, made, made,
                ]
            )
        }
    }

    /// Removes the answer for `exerciseID` in the workout in progress, in the caller's transaction: its sets or
    /// its rating changed, so the answer is worked out again (workout-notes).
    static func forgetAnswer(of exerciseID: Exercise.ID, in database: Database) throws {
        try database.execute(
            sql: """
                DELETE FROM workout_progression
                WHERE workout_id = (SELECT id FROM workout WHERE finished_at IS NULL) AND exercise_id = ?
                """,
            arguments: [exerciseID])
    }

    static func answers(ofWorkout id: String, in database: Database) throws -> [Exercise.ID: ProgressionAnswer] {
        let rows = try Row.fetchAll(
            database,
            sql: "SELECT exercise_id, direction, pounds, seconds, taken FROM workout_progression WHERE workout_id = ?",
            arguments: [id])
        return Dictionary(
            uniqueKeysWithValues: try rows.map { row in
                let text: String = row["direction"]
                guard let direction = Progression.Direction(rawValue: text) else {
                    throw StoreError.notADirection(text)
                }
                let offer = Progression(direction: direction, target: target(of: row))
                return (row["exercise_id"], ProgressionAnswer(offer, taken: row["taken"] as Int == 1))
            })
    }

    /// The weight or time Ben took for `exerciseID` in workout `id`, if he took one.
    static func taken(of exerciseID: Exercise.ID, inWorkout id: String, in database: Database) throws
        -> Progression.Target?
    {
        try Row.fetchOne(
            database,
            sql: """
                SELECT pounds, seconds FROM workout_progression
                WHERE workout_id = ? AND exercise_id = ? AND taken = 1
                """,
            arguments: [id, exerciseID]
        ).map(target(of:))
    }

    /// A row's offer: its seconds, or its pounds (the table holds one or the other, `v25`).
    private static func target(of row: Row) -> Progression.Target {
        if let seconds: Int = row["seconds"] { .seconds(seconds) } else { .pounds(row["pounds"]) }
    }
}
