import Foundation
import GRDB
import Testing
import Training

@testable import Store

extension OldRecordsStoreTests {
    /// The old app's Add exercise comes over as the live one keeps it: a change of the workout with what was done,
    /// so Session detail and History draw the exercise and its sets (completeness audit NEW 2).
    @Test func anExerciseAddedMidWorkoutComesOverAsTheWorkoutsChange() throws {
        let folder = TemporaryFolder()
        defer { folder.remove() }
        let file = try Self.oldFile(in: folder)
        let queue = try DatabaseQueue(path: file.path)
        try queue.write {
            try $0.execute(
                sql: """
                    INSERT INTO exercises (id, name, type)
                    VALUES ('lat_pulldown', 'Lat Pulldown', 'accessory'), ('leg_extension', 'Leg Extension', 'accessory');
                    INSERT INTO set_logs (id, session_id, exercise_id, set_number, actual_weight, actual_reps, status,
                        timestamp, is_adhoc)
                    VALUES ('f', 's1', 'leg_extension', 1, 90, 12, 'completed', '2026-08-09T23:10:00.000Z', 1),
                        ('d', 's1', 'lat_pulldown', 1, 120, 10, 'completed', '2026-08-09T23:00:00.000Z', 1),
                        ('e', 's1', 'lat_pulldown', 2, 120, 10, 'completed', '2026-08-09T23:03:00.000Z', 1);
                    """)
        }
        try queue.close()
        let store = try Store(.inMemory)

        _ = try store.bringOver(from: file, zone: Self.zone)

        // Lat Pulldown was first done before Leg Extension, so it is added first, however the ids fall.
        let legExtension = try #require(try store.exercises().added.first?.id)
        let workout = try #require(try store.history().runs.first?.workouts.first)
        #expect(workout.changes.map(\.exerciseID) == ["lat-pulldown", legExtension])
        #expect(workout.changes.first?.plan == WorkoutChange.Plan(sets: 2, kind: .reps, amount: 10))
        let id = try #require(workout.id)
        let detail = try #require(try store.finishedWorkout(id))
        #expect(detail.record.changes.map(\.exerciseID) == ["lat-pulldown", legExtension])
    }
}
