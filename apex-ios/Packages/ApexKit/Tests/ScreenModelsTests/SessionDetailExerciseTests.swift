import Core
import Foundation
import ScreenModels
import Store
import TestSupport
import Testing
import Training

/// Session detail's exercise card opens that exercise's Exercise detail on the path the page is on (follow-up 2 of
/// the 2026-12-02 export; the demo's `data-nav="exercise"`), and opens nothing while Edit session is open.
struct SessionDetailExerciseTests {
    private let fixture: LiveFixture

    init() throws {
        fixture = try LiveFixture()
    }

    /// Today's session started and finished through the tab, Barbell Row logged, Workout complete showing.
    private func finished() throws -> AppModel {
        let (app, live) = try fixture.started()
        let row = SetValues(pounds: 165, reps: 8)
        try fixture.store.logSet(exerciseID: "barbell-row", number: 1, values: row, at: fixture.clock.now, in: .gmt)
        live.confirmFinish()
        return app
    }

    private func rowCard(_ detail: SessionDetailModel) throws -> SessionExerciseCard {
        guard case .loaded(let page?) = detail.page else { throw Unread() }
        return try #require(page.exercises.first { $0.id == "barbell-row" })
    }

    private struct Unread: Error {}

    @Test func onHomesPathTheCardOpensItsExerciseDetail() throws {
        let app = try finished()
        app.home.openHistory()
        guard case .history(let history) = app.home.path.last, case .groups(let groups) = history.content else {
            Issue.record("no History")
            return
        }
        history.open(try #require(groups.first?.cards.first?.rows.first))
        guard case .sessionDetail(let detail) = app.home.path.last else {
            Issue.record("no Session detail")
            return
        }

        detail.open(try rowCard(detail))

        guard case .exercise(let exercise, nil) = app.home.path.last else {
            Issue.record("no Exercise detail on Home's path: \(app.home.path)")
            return
        }
        #expect(exercise.title == "Barbell Row")

        // The bell reaches it on Home's path: archived elsewhere, it says so when next shown.
        try fixture.store.archive("barbell-row", on: fixture.today.day)
        exercise.appear()
        #expect(exercise.archivedLine != nil)
    }

    @Test func onTheWorkoutTabsPathTheCardOpensItsExerciseDetail() throws {
        let app = try finished()
        app.workout.viewCompletedSession()
        let detail = try #require(app.workout.details.last)

        detail.open(try rowCard(detail))

        guard case .exercise(let exercise, nil) = app.workout.path.last else {
            Issue.record("no Exercise detail on the tab's path: \(app.workout.path)")
            return
        }
        #expect(exercise.title == "Barbell Row")
    }

    @Test func whileEditingACardOpensNothing() throws {
        let app = try finished()
        app.workout.viewCompletedSession()
        let detail = try #require(app.workout.details.last)
        let card = try rowCard(detail)
        detail.startEditing()

        detail.open(card)

        #expect(app.workout.path.count == 1)
    }
}
