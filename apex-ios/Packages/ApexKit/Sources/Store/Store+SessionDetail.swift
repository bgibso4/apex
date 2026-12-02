import Foundation
import GRDB
import Training

/// Session detail's reads and writes (`SessionDetailStorage`): one finished workout by its id, of whatever run.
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
                        FROM workout JOIN program_run AS run ON run.id = workout.run_id
                        WHERE workout.id = ? AND workout.finished_at IS NOT NULL
                        """,
                    arguments: [Stored.id(id)])
            else { return nil }
            let runID: String = row["run_id"]
            let record = try Self.workout(row, in: database, withWhatItHolds: true)
            return FinishedWorkout(
                id: id,
                run: ProgramRun(
                    programID: row["program_id"],
                    startedOn: try Self.day(row["started_on"]),
                    pauses: try Self.pauses(ofRun: runID, in: database),
                    weekStarts: try Self.weekStarts(ofRun: runID, in: database)
                ),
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
}
