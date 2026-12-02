import Foundation
import GRDB
import Training

/// The `workout_note` table: what Ben wrote about a workout, its own note and its exercises'. Read with the
/// workout; written by Edit session's one write (`saveWorkout`) and, while the workout runs, by a card's Note.
extension Store {
    /// The card's Note: `exerciseID`'s note in the workout in progress is made, changed in place, or removed when
    /// `text` is blank (`WorkoutNotes`). The workout's other notes stay. With no workout in progress it throws.
    public func note(exerciseID: Exercise.ID, _ text: String) throws {
        let changed = Stored.instant(now())
        try write { database in
            guard
                let workoutID = try String.fetchOne(database, sql: "SELECT id FROM workout WHERE finished_at IS NULL")
            else { throw StoreError.noWorkout }
            var notes = try Self.notes(ofWorkout: workoutID, in: database)
            notes[exerciseID] = text
            try Self.replaceNotes(of: workoutID, with: notes, changed: changed, in: database)
        }
    }

    static func notes(ofWorkout id: String, in database: Database) throws -> WorkoutNotes {
        let rows = try Row.fetchAll(
            database, sql: "SELECT exercise_id, text FROM workout_note WHERE workout_id = ?", arguments: [id])
        return WorkoutNotes(
            Dictionary(uniqueKeysWithValues: rows.map { ($0["exercise_id"] as Exercise.ID?, $0["text"] as String) }))
    }

    /// In the caller's transaction: each note `notes` holds is changed in place or made, and every other note of the
    /// workout goes (one emptied, or an exercise's removed with it).
    static func replaceNotes(
        of workout: String, with notes: WorkoutNotes, changed: String, in database: Database
    ) throws {
        let kept = notes.texts
        try database.execute(
            sql: """
                DELETE FROM workout_note WHERE workout_id = ?
                    AND COALESCE(exercise_id, '') NOT IN (\(databaseQuestionMarks(count: kept.count)))
                """,
            arguments: StatementArguments([workout] + kept.keys.map { $0 ?? "" }))
        for (exerciseID, text) in kept {
            try database.execute(
                sql: """
                    UPDATE workout_note SET text = ?, updated_at = MAX(?, created_at)
                    WHERE workout_id = ? AND exercise_id IS ? AND text <> ?
                    """,
                arguments: [text, changed, workout, exerciseID, text])
            try database.execute(
                sql: """
                    INSERT INTO workout_note (id, workout_id, exercise_id, text, created_at, updated_at)
                    SELECT ?, ?, ?, ?, ?, ?
                    WHERE NOT EXISTS (SELECT 1 FROM workout_note WHERE workout_id = ? AND exercise_id IS ?)
                    """,
                arguments: [Stored.id(UUID()), workout, exerciseID, text, changed, changed, workout, exerciseID])
        }
    }
}
