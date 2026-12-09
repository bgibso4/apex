import Core
import Foundation
import GRDB
import Testing
import Training

@testable import Store

/// An old run of a program this build does not have is written as workouts without a program (Ben, 2026-12-09,
/// issue 234), and the app reads them back as History's. Made-up rows, never his data.
struct OldRecordsWithoutProgramStoreTests {
    @Test func aSessionOfAProgramNotHereIsWrittenWithoutARunAndReadBack() throws {
        let folder = TemporaryFolder()
        defer { folder.remove() }
        let file = try OldRecordsStoreTests.oldFile(in: folder)
        let queue = try DatabaseQueue(path: file.path)
        try queue.write { database in
            try database.execute(
                sql: """
                    INSERT INTO programs (id, name, duration_weeks, created_date, status, definition_json,
                        activated_date, completed_date)
                    VALUES ('v2', 'Functional Athlete v2', 2, '2026-03-01', 'completed', '{}', '2026-03-09',
                        '2026-03-20');
                    INSERT INTO sessions (id, program_id, week_number, block_name, day_template_id, scheduled_day,
                        actual_day, date, notes, started_at, completed_at)
                    VALUES ('v2-1', 'v2', 1, 'Base', 'monday', 'monday', 'monday', '2026-03-09', NULL,
                        '2026-03-09T15:00:00.000Z', '2026-03-09T16:00:00.000Z');
                    INSERT INTO set_logs (id, session_id, exercise_id, set_number, actual_weight, actual_reps, rpe,
                        status, timestamp)
                    VALUES ('v1', 'v2-1', 'back_squat', 1, 205, 5, 7, 'completed', '2026-03-09T15:10:00.000Z'),
                        ('v2', 'v2-1', 'back_squat', 2, 205, 5, 7, 'completed', '2026-03-09T15:15:00.000Z');
                    INSERT INTO weight_adjustments (id, exercise_id, program_id, session_id, old_weight, new_weight,
                        reason)
                    VALUES ('w2', 'back_squat', 'v2', 'v2-1', 205, 210, 'easy');
                    """)
        }
        try queue.close()
        let store = try Store(.inMemory)

        let report = try store.bringOver(from: file, zone: OldRecordsStoreTests.zone)

        #expect(report.withoutProgram == ["Functional Athlete v2": 1])
        #expect(report.written.workouts == 2)
        let history = try store.history()
        #expect(history.runs.map(\.run.programID) == ["pillars"])
        let workout = try #require(history.withoutProgram.first)
        #expect(history.withoutProgram.count == 1)
        #expect(workout.place == nil)
        #expect(workout.sets.map(\.values.pounds) == [205, 205])
        #expect(workout.ratings == ["back-squat": 7])
        #expect(workout.changes.map(\.exerciseID) == ["back-squat"])
        let progressions = try store.queue.read { database in
            try Int.fetchOne(
                database,
                sql: "SELECT COUNT(*) FROM workout_progression WHERE workout_id = ? AND taken = 1",
                arguments: [workout.id.map(Stored.id)])
        }
        #expect(progressions == 1)
    }
}
