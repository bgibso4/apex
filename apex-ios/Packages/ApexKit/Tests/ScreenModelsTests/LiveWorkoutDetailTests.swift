import Core
import Foundation
import ScreenModels
import Store
import TestSupport
import Testing
import Training

/// A live card's Detail pushes the exercise's Exercise detail on the Workout tab, and its Show all rows push its
/// Rep records and Sessions (the live demo's `onDetail`; plan 2026-12-02-exercise-detail, rule 6). The Workout
/// demo's Pillars, started on 2026-08-03, on Thursday 2026-08-20.
struct LiveWorkoutDetailTests {
    private let store: Store
    private let bell = StorageBell()
    private let today = Today("2026-08-20")
    private let clock = Moment(1_787_234_400)  // 2026-08-20T14:00:00Z

    init() throws {
        store = try Store(.inMemory, bell: bell)
    }

    private func started() throws -> (AppModel, LiveWorkoutModel) {
        try store.startRun(of: "pillars", on: try #require(Day(iso: "2026-08-03")))
        let today = today
        let clock = clock
        let programs = ProgramsModel(
            programs: Program.samples, storage: store, today: { today.day }, now: { clock.now }, zone: { .gmt })
        let app = AppModel(home: HomeModel(programs: programs), bell: bell)
        app.workout.start()
        return (app, try #require(app.workout.live))
    }

    private func shown(_ app: AppModel) throws -> ExerciseDetailModel {
        guard case .exercise(let detail, nil) = app.workout.path.last else { throw NotShown() }
        return detail
    }

    private struct NotShown: Error {}

    @Test func detailPushesTheExercise() throws {
        let (app, live) = try started()
        let exercise = try #require(live.session.exercises.first?.exercise)

        live.detail(exercise.id)

        #expect(try shown(app).title == exercise.name)
    }

    @Test func showAllPushesTheRecordsAndTheSessions() throws {
        let (app, live) = try started()
        live.detail(try #require(live.session.exercises.first?.exercise.id))
        let detail = try shown(app)

        detail.showAllRecords()
        guard case .exercise(let records, .records) = app.workout.path.last else { throw NotShown() }
        #expect(records === detail)

        detail.showAllSessions()
        guard case .exercise(let sessions, .sessions) = app.workout.path.last else { throw NotShown() }
        #expect(sessions === detail)
    }
}
