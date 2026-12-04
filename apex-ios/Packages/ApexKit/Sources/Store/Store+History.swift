import Core
import Foundation
import GRDB
import Training

/// History's read (`HistoryStorage`): every run with a finished workout, and the finished workouts without a program,
/// all with their sets, ratings and ticked protocols (the Program summary's Protocols). A fixed number of statements for the whole of it, never a
/// few for each workout (`HistoryStoreTests`). A finished workout has no timer, so none is read.
extension Store: HistoryStorage {
    public func history() throws -> WorkoutHistory {
        // One read: the runs and their workouts are of one moment.
        try queue.read { database in
            let workouts = try Self.finishedWorkouts(in: database)
            let runs = try Row.fetchAll(
                database,
                sql: "SELECT id, program_id, started_on, ended_on FROM program_run ORDER BY started_on, created_at, id")
            let ofRuns: [RunHistory] = try runs.compactMap { run in
                guard let ofRun = workouts[run["id"] as String?] else { return nil }
                return RunHistory(
                    id: run["id"],
                    run: try Self.run(run, in: database, workouts: ofRun),
                    workouts: ofRun,
                    endedOn: try (run["ended_on"] as String?).map(Self.day)
                )
            }
            return WorkoutHistory(runs: ofRuns, withoutProgram: workouts[nil] ?? [])
        }
    }

    public func finishedWorkoutDays() throws -> Set<Day> {
        try queue.read { database in
            let rows = try Row.fetchAll(
                database,
                sql: """
                    SELECT id, week, session_id, started_at, started_zone, finished_at FROM workout
                    WHERE finished_at IS NOT NULL
                    """)
            return Set(try rows.map { try Self.workout($0, in: database, withWhatItHolds: false).day })
        }
    }

    /// A row of `workout_set` with the columns the set reads select, as a set.
    static func loggedSet(_ row: Row) throws -> LoggedSet {
        LoggedSet(
            exerciseID: row["exercise_id"],
            number: row["set_number"],
            values: SetValues(
                pounds: row["pounds"],
                reps: row["reps"],
                seconds: row["seconds"],
                meters: row["meters"],
                kilograms: row["kilograms"]),
            loggedAt: try (row["logged_at"] as String?).map(Stored.date),
            restSkipped: row["rest_skipped"] as Int == 1
        )
    }

    private static let finished = "SELECT id FROM workout WHERE finished_at IS NOT NULL"

    /// Every finished workout with its sets, ratings and ticks, by its run's id (nil: without a program), each run's
    /// by when they started.
    private static func finishedWorkouts(in database: Database) throws -> [String?: [WorkoutRecord]] {
        let sets = try setsOfFinishedWorkouts(in: database)
        let (ratings, setCounts) = try exercisesOfFinishedWorkouts(in: database)
        let ticks = try ticksOfFinishedWorkouts(in: database)
        let changes = try changes(ofWorkouts: "workout_id IN (\(finished))", in: database)
        var workouts: [String?: [WorkoutRecord]] = [:]
        for row in try Row.fetchAll(
            database,
            sql: """
                SELECT id, run_id, week, session_id, started_at, started_zone, finished_at FROM workout
                WHERE finished_at IS NOT NULL ORDER BY started_at, id
                """)
        {
            let id: String = row["id"]
            let bare = try workout(row, in: database, withWhatItHolds: false)
            workouts[row["run_id"] as String?, default: []].append(
                WorkoutRecord(
                    place: bare.place,
                    startedAt: bare.startedAt,
                    zone: bare.zone,
                    finishedAt: bare.finishedAt,
                    sets: sets[id] ?? [],
                    ticked: ticks[id] ?? [],
                    ratings: ratings[id] ?? [:],
                    changes: changes[id] ?? [],
                    setCounts: setCounts[id] ?? [:],
                    id: bare.id
                ))
        }
        return workouts
    }

    /// The sets of every finished workout, by the workout's id.
    private static func setsOfFinishedWorkouts(in database: Database) throws -> [String: [LoggedSet]] {
        var sets: [String: [LoggedSet]] = [:]
        for row in try Row.fetchAll(
            database,
            sql: """
                SELECT workout_id, exercise_id, set_number, pounds, reps, seconds, meters, kilograms, logged_at,
                    rest_skipped
                FROM workout_set WHERE workout_id IN (\(finished)) ORDER BY exercise_id, set_number
                """)
        {
            sets[row["workout_id"], default: []].append(try loggedSet(row))
        }
        return sets
    }

    /// The ratings and Edit sets' counts of every finished workout, by the workout's id: one statement.
    private static func exercisesOfFinishedWorkouts(
        in database: Database
    ) throws -> (ratings: [String: [Exercise.ID: Int]], setCounts: [String: [Exercise.ID: Int]]) {
        var ratings: [String: [Exercise.ID: Int]] = [:]
        var setCounts: [String: [Exercise.ID: Int]] = [:]
        for row in try Row.fetchAll(
            database,
            sql: """
                SELECT workout_id, exercise_id, rpe, sets FROM workout_exercise
                WHERE (rpe IS NOT NULL OR sets IS NOT NULL) AND workout_id IN (\(finished))
                """)
        {
            if let rpe = row["rpe"] as Int? { ratings[row["workout_id"], default: [:]][row["exercise_id"]] = rpe }
            if let sets = row["sets"] as Int? { setCounts[row["workout_id"], default: [:]][row["exercise_id"]] = sets }
        }
        return (ratings, setCounts)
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
