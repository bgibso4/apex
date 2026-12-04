import Foundation
import GRDB
import Training

/// The set running, stopped as the workout ends (`finishWorkout`, `Store+ProgramRuns.swift`): ▶ writes the timer
/// with the workouts (`startTimer`, `Store+Workouts.swift`).
extension Store {
    /// Stops the set running in the workout in progress, in the caller's transaction, as it is finished: logged
    /// with the whole seconds done by `moment`, at that moment, in the zone ▶ was pressed in, by the rule ■ follows
    /// (`LiveWorkout.Running.secondsDone`: at least 1, never more than its set time; one that had run out is logged
    /// at the moment it ran out). A set with no set time is a set to failure: logged with the time held. A timer
    /// with no set (one started before ▶ kept its numbers) goes, logging nothing. Issue 152, item 17: Ben, "a
    /// half-done set should be saved".
    /// Its exercise's answer and skip reason go, as with `logSet`; the row is changed at `changed`, the store's
    /// clock. Returns the moment the set is logged at; nil with none running. `open` is which workouts: the one in
    /// progress, or only the run's (`Store+ProgramRuns.swift`: a run's end leaves a workout without a program as it is).
    @discardableResult
    static func stopTimers(
        at moment: Date,
        changed: String,
        of open: String = "SELECT id FROM workout WHERE finished_at IS NULL",
        in database: Database
    ) throws -> Date? {
        let row = try Row.fetchOne(
            database,
            sql: """
                SELECT timer.exercise_id, timer.set_number, timer.started_at, timer.started_zone, workout_set.seconds
                FROM workout_timer AS timer
                JOIN workout_set ON workout_set.workout_id = timer.workout_id
                    AND workout_set.exercise_id = timer.exercise_id AND workout_set.set_number = timer.set_number
                WHERE timer.workout_id IN (\(open)) AND workout_set.logged_at IS NULL
                    AND (workout_set.seconds IS NULL OR workout_set.seconds > 0)
                """)
        var logged: Date?
        if let row {
            let running = LiveWorkout.Running(
                exerciseID: row["exercise_id"],
                number: row["set_number"],
                seconds: row["seconds"],
                startedAt: try Stored.date(row["started_at"]))
            let stopped = running.stopped(at: moment)
            try database.execute(
                sql: """
                    UPDATE workout_set SET seconds = ?, logged_at = ?, logged_zone = ?, rest_skipped = 0,
                        updated_at = MAX(?, created_at)
                    WHERE workout_id IN (\(open)) AND exercise_id = ? AND set_number = ?
                    """,
                arguments: [
                    stopped.seconds, Stored.instant(stopped.moment), row["started_zone"] as String,
                    changed, running.exerciseID, running.number,
                ]
            )
            try forgetAnswer(of: running.exerciseID, in: database)
            try forgetSkipReason(of: running.exerciseID, in: database)
            logged = stopped.moment
        }
        try database.execute(sql: "DELETE FROM workout_timer WHERE workout_id IN (\(open))")
        return logged
    }
}
