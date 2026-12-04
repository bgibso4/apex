import Foundation
import GRDB
import Training

/// Session detail's reads and writes (`SessionDetailStorage`): one finished workout by its id, of whatever run or
/// of none.
extension Store: SessionDetailStorage {
    public func finishedWorkout(_ id: UUID) throws -> FinishedWorkout? {
        // One read: the workout, its run and the histories before it are of one moment.
        try queue.read { database in
            guard
                let row = try Row.fetchOne(
                    database,
                    sql: """
                        SELECT workout.id, workout.run_id, workout.week, workout.session_id, workout.started_at,
                            workout.started_zone, workout.finished_at, run.program_id, run.started_on
                        FROM workout LEFT JOIN program_run AS run ON run.id = workout.run_id
                        WHERE workout.id = ? AND workout.finished_at IS NOT NULL
                        """,
                    arguments: [Stored.id(id)])
            else { return nil }
            let record = try Self.workout(row, in: database, withWhatItHolds: true)
            // A workout without a program has no run, and no run's workouts are read for it.
            let run = try (row["run_id"] as String?).map { runID in
                try Self.run(
                    id: runID,
                    programID: row["program_id"],
                    startedOn: row["started_on"],
                    in: database,
                    workouts: try Self.finishedWorkouts(ofRun: runID, in: database)
                )
            }
            return FinishedWorkout(
                run: run,
                record: record,
                histories: try Self.liftHistories(
                    of: Array(Set(record.sets.map(\.exerciseID))).sorted(),
                    startedBefore: record.startedAt,
                    in: database
                )
            )
        }
    }

    public func deleteWorkout(_ id: UUID) throws {
        try write { database in
            try Self.removeWorkouts(
                where: "finished_at IS NOT NULL AND id = ?", arguments: [Stored.id(id)], in: database)
        }
    }

    public func saveWorkout(_ id: UUID, _ edit: SessionEdit) throws {
        guard edit.finishedAt >= edit.startedAt else { throw StoreError.endsBeforeItStarts }
        let changed = Stored.instant(now())
        let workout = Stored.id(id)
        try write { database in
            try database.execute(
                sql: """
                    UPDATE workout SET started_at = ?, finished_at = ?, updated_at = MAX(?, created_at)
                    WHERE id = ? AND finished_at IS NOT NULL
                    """,
                arguments: [Stored.instant(edit.startedAt), Stored.instant(edit.finishedAt), changed, workout])
            guard database.changesCount == 1 else { throw StoreError.noFinishedWorkout }
            try Self.replaceSets(of: workout, with: edit.sets, changed: changed, in: database)
            try Self.replaceRatings(of: workout, with: edit.ratings, changed: changed, in: database)
            try Self.replaceTicks(of: workout, with: edit.ticked, at: edit.finishedAt, changed: changed, in: database)
            try Self.replaceNotes(of: workout, with: edit.notes, changed: changed, in: database)
        }
    }

    /// Each set kept is changed in place, keeping its zone; a new one is in the workout's zone. Every other set
    /// goes, and an exercise with a set logged loses its skip reason.
    static func replaceSets(
        of workout: String, with sets: [LoggedSet], changed: String, in database: Database
    ) throws {
        for set in sets {
            try database.execute(
                sql: """
                    INSERT INTO workout_set (id, workout_id, exercise_id, set_number, pounds, reps, seconds, meters,
                        kilograms, logged_at, logged_zone, created_at, updated_at)
                    SELECT ?, id, ?, ?, ?, ?, ?, ?, ?, ?, started_zone, ?, ? FROM workout WHERE id = ?
                    ON CONFLICT (workout_id, exercise_id, set_number) DO UPDATE SET
                        pounds = excluded.pounds, reps = excluded.reps, seconds = excluded.seconds,
                        meters = excluded.meters, kilograms = excluded.kilograms, logged_at = excluded.logged_at,
                        logged_zone = COALESCE(logged_zone, excluded.logged_zone),
                        updated_at = MAX(excluded.updated_at, created_at)
                    """,
                arguments: [
                    Stored.id(UUID()), set.exerciseID, set.number, set.values.pounds, set.values.reps,
                    set.values.seconds, set.values.meters, set.values.kilograms, set.loggedAt.map(Stored.instant),
                    changed, changed, workout,
                ])
        }
        try database.execute(
            sql: """
                DELETE FROM workout_set WHERE workout_id = ?
                    AND exercise_id || '|' || set_number NOT IN (\(databaseQuestionMarks(count: sets.count)))
                """,
            arguments: StatementArguments([workout] + sets.map { "\($0.exerciseID)|\($0.number)" }))
        try database.execute(
            sql: """
                DELETE FROM workout_skip_reason WHERE workout_id = ?
                    AND exercise_id IN (\(databaseQuestionMarks(count: sets.count)))
                """,
            arguments: StatementArguments([workout] + sets.map(\.exerciseID)))
    }

    static func replaceRatings(
        of workout: String, with ratings: [Exercise.ID: Int], changed: String, in database: Database
    ) throws {
        // A row that holds Edit sets' count stays, its RPE emptied: the count is not the form's to change.
        try database.execute(
            sql: """
                UPDATE workout_exercise SET rpe = NULL, updated_at = MAX(?, created_at)
                WHERE workout_id = ? AND sets IS NOT NULL
                    AND exercise_id NOT IN (\(databaseQuestionMarks(count: ratings.count)))
                """,
            arguments: StatementArguments([changed, workout] + Array(ratings.keys)))
        try database.execute(
            sql: """
                DELETE FROM workout_exercise WHERE workout_id = ? AND sets IS NULL
                    AND exercise_id NOT IN (\(databaseQuestionMarks(count: ratings.count)))
                """,
            arguments: StatementArguments([workout] + Array(ratings.keys)))
        for (exerciseID, rpe) in ratings.sorted(by: { $0.key < $1.key }) {
            try database.execute(
                sql: """
                    INSERT INTO workout_exercise (id, workout_id, exercise_id, rpe, created_at, updated_at)
                    VALUES (?, ?, ?, ?, ?, ?)
                    ON CONFLICT (workout_id, exercise_id) DO UPDATE SET
                        rpe = excluded.rpe, updated_at = MAX(excluded.updated_at, created_at)
                    """,
                arguments: [Stored.id(UUID()), workout, exerciseID, rpe, changed, changed])
        }
    }

    /// A protocol ticked in edit is ticked at the workout's end, in its zone; one ticked before keeps its moment.
    static func replaceTicks(
        of workout: String, with ticked: Set<ProtocolTick>, at end: Date, changed: String, in database: Database
    ) throws {
        let kept = ticked.sorted { ($0.part.rawValue, $0.name) < ($1.part.rawValue, $1.name) }
        try database.execute(
            sql: """
                DELETE FROM workout_protocol WHERE workout_id = ?
                    AND part || '|' || name NOT IN (\(databaseQuestionMarks(count: kept.count)))
                """,
            arguments: StatementArguments([workout] + kept.map { "\($0.part.rawValue)|\($0.name)" }))
        for tick in kept {
            try database.execute(
                sql: """
                    INSERT INTO workout_protocol (id, workout_id, part, name, ticked_at, ticked_zone, created_at,
                        updated_at)
                    SELECT ?, id, ?, ?, ?, started_zone, ?, ? FROM workout WHERE id = ?
                    ON CONFLICT (workout_id, part, name) DO NOTHING
                    """,
                arguments: [
                    Stored.id(UUID()), tick.part.rawValue, tick.name, Stored.instant(end), changed, changed, workout,
                ])
        }
    }
}
