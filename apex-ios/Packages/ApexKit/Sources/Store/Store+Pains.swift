import Foundation
import GRDB
import Training

/// The `workout_pain` table: the pain Ben gave a finished workout at Home's next-day check-in (`CheckInStorage`).
/// Discard and Delete remove it with the workout (`removeWorkouts`).
extension Store: CheckInStorage {
    public func latestFinishedWorkout() throws -> PainCheckIn? {
        try queue.read { database in
            guard
                let row = try Row.fetchOne(
                    database,
                    sql: """
                        SELECT workout.id, workout.week, workout.session_id, workout.started_at,
                            workout.started_zone, workout.finished_at, run.program_id, pain.pain
                        FROM workout
                        JOIN program_run AS run ON run.id = workout.run_id
                        LEFT JOIN workout_pain AS pain ON pain.workout_id = workout.id
                        WHERE workout.finished_at IS NOT NULL
                        ORDER BY workout.started_at DESC, workout.id DESC
                        LIMIT 1
                        """)
            else { return nil }
            return PainCheckIn(
                workout: try Self.workout(row, in: database, withWhatItHolds: false),
                programID: row["program_id"],
                pain: row["pain"]
            )
        }
    }

    public func ratePain(_ pain: Int, ofWorkout id: UUID, at moment: Date, in zone: TimeZone) throws {
        let changed = Stored.instant(now())
        try write { database in
            try database.execute(
                sql: """
                    INSERT INTO workout_pain (id, workout_id, pain, rated_at, rated_zone, created_at, updated_at)
                    SELECT ?, id, ?, ?, ?, ?, ? FROM workout WHERE id = ? AND finished_at IS NOT NULL
                    ON CONFLICT (workout_id) DO UPDATE SET
                        pain = excluded.pain, rated_at = excluded.rated_at, rated_zone = excluded.rated_zone,
                        updated_at = MAX(excluded.updated_at, created_at)
                    """,
                arguments: [
                    Stored.id(UUID()), pain, Stored.instant(moment), zone.identifier, changed, changed, Stored.id(id),
                ])
            guard database.changesCount == 1 else { throw StoreError.noFinishedWorkout }
        }
    }
}
