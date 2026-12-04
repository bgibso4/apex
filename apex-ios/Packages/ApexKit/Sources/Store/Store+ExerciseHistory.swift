import Foundation
import GRDB
import Training

/// An exercise's history, read over the finished workouts of every run (`workout`, `workout_set`,
/// `workout_exercise`, `workout_progression`): its last time, which the live workout starts from, and its heaviest
/// weight for each count of reps, which its PRs are judged against.
extension Store {
    /// For each exercise, the finished workout that logged it latest (by its start, then its id: never by the
    /// order rows went in), of a program or not, its logged sets in order and its rating there.
    public func lastTimes(of exerciseIDs: [Exercise.ID]) throws -> [Exercise.ID: LastTime] {
        try queue.read { database in
            var found: [Exercise.ID: LastTime] = [:]
            for exerciseID in exerciseIDs {
                let workout = try Row.fetchOne(
                    database,
                    sql: """
                        SELECT workout.id, run.program_id, workout.week, workout.session_id FROM workout
                        LEFT JOIN program_run AS run ON run.id = workout.run_id
                        WHERE finished_at IS NOT NULL AND EXISTS (
                            SELECT 1 FROM workout_set
                            WHERE workout_id = workout.id AND exercise_id = ? AND logged_at IS NOT NULL)
                        ORDER BY started_at DESC, workout.id DESC LIMIT 1
                        """,
                    arguments: [exerciseID])
                guard let workout else { continue }
                let workoutID: String = workout["id"]
                let programID: String? = workout["program_id"]
                let week: Int? = workout["week"]
                let sessionID: String? = workout["session_id"]
                let sets = try Self.sets(ofWorkout: workoutID, in: database)
                    .filter { $0.exerciseID == exerciseID && $0.isLogged }
                let exercise = try Row.fetchOne(
                    database,
                    sql: "SELECT rpe, sets FROM workout_exercise WHERE workout_id = ? AND exercise_id = ?",
                    arguments: [workoutID, exerciseID])
                found[exerciseID] = LastTime(
                    sets: Dictionary(uniqueKeysWithValues: sets.map { ($0.number, $0.values) }),
                    rpe: exercise?["rpe"],
                    // Without a program it was done nowhere a program knows: no origin.
                    origin: programID.flatMap { programID in
                        week.flatMap { week in
                            sessionID.map { LastTime.Origin(programID: programID, week: week, sessionID: $0) }
                        }
                    },
                    taken: try Self.taken(of: exerciseID, inWorkout: workoutID, in: database),
                    plannedSets: exercise?["sets"]
                )
            }
            return found
        }
    }

    public func liftHistories(of exerciseIDs: [Exercise.ID]) throws -> [Exercise.ID: LiftHistory] {
        try queue.read { try Self.liftHistories(of: exerciseIDs, startedBefore: nil, in: $0) }
    }

    /// The heaviest weight for each count of reps of each of `exerciseIDs`, over the logged sets of finished
    /// workouts, of any run, that started before `moment` (all of them with nil).
    static func liftHistories(
        of exerciseIDs: [Exercise.ID], startedBefore moment: Date?, in database: Database
    ) throws -> [Exercise.ID: LiftHistory] {
        guard !exerciseIDs.isEmpty else { return [:] }
        let marks = Array(repeating: "?", count: exerciseIDs.count).joined(separator: ", ")
        var arguments = StatementArguments(exerciseIDs)
        if let moment { arguments += [Stored.instant(moment)] }
        let rows = try Row.fetchAll(
            database,
            sql: """
                SELECT workout_set.exercise_id, workout_set.reps, MAX(workout_set.pounds) AS pounds
                FROM workout_set JOIN workout ON workout.id = workout_set.workout_id
                WHERE workout.finished_at IS NOT NULL AND workout_set.logged_at IS NOT NULL
                    AND workout_set.pounds > 0 AND workout_set.reps > 0
                    AND workout_set.exercise_id IN (\(marks))
                    \(moment == nil ? "" : "AND workout.started_at < ?")
                GROUP BY workout_set.exercise_id, workout_set.reps
                """,
            arguments: arguments)
        var heaviest: [Exercise.ID: [Int: Double]] = [:]
        for row in rows {
            heaviest[row["exercise_id"], default: [:]][row["reps"]] = row["pounds"]
        }
        return heaviest.mapValues(LiftHistory.init(heaviest:))
    }
}
