import Foundation
import GRDB
import Training

/// History's read (`HistoryStorage`): every run with a finished workout, and those workouts with their sets, ratings
/// and ticked protocols (the Program summary's Protocols). A fixed number of statements for the whole of it, never a
/// few for each workout (`HistoryStoreTests`). A finished workout has no timer, so none is read.
extension Store: HistoryStorage {
    public func history() throws -> [RunHistory] {
        // One read: the runs and their workouts are of one moment.
        try queue.read { database in
            let workouts = try Self.finishedWorkouts(in: database)
            let runs = try Row.fetchAll(
                database,
                sql: "SELECT id, program_id, started_on, ended_on FROM program_run ORDER BY started_on, created_at, id")
            return try runs.compactMap { run in
                guard let ofRun = workouts[run["id"]] else { return nil }
                return RunHistory(
                    id: run["id"],
                    run: try Self.run(run, in: database, workouts: ofRun),
                    workouts: ofRun,
                    endedOn: try (run["ended_on"] as String?).map(Self.day)
                )
            }
        }
    }

    /// A row of `workout_set` with the columns the set reads select, as a set.
    static func loggedSet(_ row: Row) throws -> LoggedSet {
        LoggedSet(
            exerciseID: row["exercise_id"],
            number: row["set_number"],
            values: SetValues(
                pounds: row["pounds"], reps: row["reps"], seconds: row["seconds"], meters: row["meters"]),
            loggedAt: try (row["logged_at"] as String?).map(Stored.date),
            restSkipped: row["rest_skipped"] as Int == 1
        )
    }

    private static let finished = "SELECT id FROM workout WHERE finished_at IS NOT NULL"

    /// Every finished workout with its sets, ratings and ticks, by its run's id, each run's by when they started.
    private static func finishedWorkouts(in database: Database) throws -> [String: [WorkoutRecord]] {
        let sets = try setsOfFinishedWorkouts(in: database)
        let ratings = try ratingsOfFinishedWorkouts(in: database)
        let ticks = try ticksOfFinishedWorkouts(in: database)
        let changes = try changesOfFinishedWorkouts(in: database)
        var workouts: [String: [WorkoutRecord]] = [:]
        for row in try Row.fetchAll(
            database,
            sql: """
                SELECT id, run_id, week, session_id, started_at, started_zone, finished_at FROM workout
                WHERE finished_at IS NOT NULL ORDER BY started_at, id
                """)
        {
            let id: String = row["id"]
            let bare = try workout(row, in: database, withWhatItHolds: false)
            workouts[row["run_id"], default: []].append(
                WorkoutRecord(
                    week: bare.week,
                    sessionID: bare.sessionID,
                    startedAt: bare.startedAt,
                    zone: bare.zone,
                    finishedAt: bare.finishedAt,
                    sets: sets[id] ?? [],
                    ticked: ticks[id] ?? [],
                    ratings: ratings[id] ?? [:],
                    changes: changes[id] ?? [],
                    id: bare.id
                ))
        }
        return workouts
    }

    /// The exercises swapped in and added in every finished workout, by the workout's id, each workout's by when
    /// they were made; an exercise Ben made comes with its change.
    private static func changesOfFinishedWorkouts(in database: Database) throws -> [String: [WorkoutChange]] {
        let made = Dictionary(
            uniqueKeysWithValues: try addedExercises(
                in: database,
                where: "id IN (SELECT exercise_id FROM workout_change WHERE workout_id IN (\(finished)))"
            ).map { ($0.id, $0) })
        var changes: [String: [WorkoutChange]] = [:]
        for row in try Row.fetchAll(
            database,
            sql: """
                SELECT workout_id, exercise_id, replaces FROM workout_change
                WHERE workout_id IN (\(finished)) ORDER BY created_at, id
                """)
        {
            changes[row["workout_id"], default: []].append(
                WorkoutChange(
                    exerciseID: row["exercise_id"], replaces: row["replaces"], stored: made[row["exercise_id"]]))
        }
        return changes
    }

    /// The sets of every finished workout, by the workout's id.
    private static func setsOfFinishedWorkouts(in database: Database) throws -> [String: [LoggedSet]] {
        var sets: [String: [LoggedSet]] = [:]
        for row in try Row.fetchAll(
            database,
            sql: """
                SELECT workout_id, exercise_id, set_number, pounds, reps, seconds, meters, logged_at, rest_skipped
                FROM workout_set WHERE workout_id IN (\(finished)) ORDER BY exercise_id, set_number
                """)
        {
            sets[row["workout_id"], default: []].append(try loggedSet(row))
        }
        return sets
    }

    /// The ratings of every finished workout, by the workout's id.
    private static func ratingsOfFinishedWorkouts(in database: Database) throws -> [String: [Exercise.ID: Int]] {
        var ratings: [String: [Exercise.ID: Int]] = [:]
        for row in try Row.fetchAll(
            database,
            sql: """
                SELECT workout_id, exercise_id, rpe FROM workout_exercise
                WHERE rpe IS NOT NULL AND workout_id IN (\(finished))
                """)
        {
            ratings[row["workout_id"], default: [:]][row["exercise_id"]] = row["rpe"]
        }
        return ratings
    }

    /// The ticked protocols of every finished workout, by the workout's id.
    private static func ticksOfFinishedWorkouts(in database: Database) throws -> [String: Set<ProtocolTick>] {
        var ticks: [String: Set<ProtocolTick>] = [:]
        for row in try Row.fetchAll(
            database, sql: "SELECT workout_id, part, name FROM workout_protocol WHERE workout_id IN (\(finished))")
        {
            if let part = ProtocolPart(rawValue: row["part"]) {
                ticks[row["workout_id"], default: []].insert(ProtocolTick(part, row["name"]))
            }
        }
        return ticks
    }
}
