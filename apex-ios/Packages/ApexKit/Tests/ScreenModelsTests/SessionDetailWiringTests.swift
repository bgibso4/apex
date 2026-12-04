import Core
import Foundation
import ScreenModels
import Store
import TestSupport
import Testing
import Training

/// The three ways into Session detail (session-decisions, Inherited: History rows, the day's card, Workout
/// complete), each opening the workout it shows, and what a delete there leaves behind.
struct SessionDetailWiringTests {
    private let fixture: LiveFixture

    init() throws {
        fixture = try LiveFixture()
    }

    /// Today's session started and finished through the tab, Workout complete showing.
    private func finished() throws -> (AppModel, UUID) {
        let (app, live) = try fixture.started()
        let row = SetValues(pounds: 165, reps: 8)
        try fixture.store.logSet(exerciseID: "barbell-row", number: 1, values: row, at: fixture.clock.now, in: .gmt)
        let id = try #require(try fixture.store.openWorkout()?.id)
        live.confirmFinish()
        return (app, id)
    }

    @Test func workoutCompletesViewSessionOpensTheWorkoutJustFinished() throws {
        let (app, id) = try finished()

        app.workout.viewCompletedSession()

        #expect(app.workout.details.map(\.id) == [id])
    }

    /// Deleted from Workout complete's View session: nothing is left to show there, so the tab is on today.
    @Test func deletingFromWorkoutCompleteBringsTheTabBackOnToday() throws {
        let (app, _) = try finished()
        app.workout.viewCompletedSession()

        try #require(app.workout.details.last).confirmDelete()

        #expect(app.workout.path.isEmpty)
        #expect(app.workout.complete == nil)
    }

    @Test func theDoneCardsViewSessionOpensItsWorkout() throws {
        let (app, id) = try finished()
        app.workout.done()

        app.workout.viewShownSession()

        #expect(app.workout.details.map(\.id) == [id])
    }

    @Test func aHistoryRowOpensItsWorkoutAndADeleteTakesItOff() throws {
        let (app, id) = try finished()
        app.home.openHistory()
        guard case .history(let history) = app.home.path.last, case .groups(let groups) = history.content else {
            Issue.record("no History")
            return
        }
        let row = try #require(groups.first?.cards.first?.rows.first)

        history.open(row)
        guard case .sessionDetail(let detail) = app.home.path.last else {
            Issue.record("no Session detail")
            return
        }
        #expect(detail.id == id)
        detail.confirmDelete()

        #expect(app.home.path.count == 1)
        history.appear()
        #expect(history.content == .noHistory)
    }

    /// From History a workout opens at its top; from its exercise's Exercise detail, a session row opens its workout
    /// at that exercise (APEX README, Exercise detail: "already scrolled to the exercise"; audit row 10).
    @Test func homesExerciseDetailOpensASessionAtTheExercise() throws {
        let (app, _) = try finished()
        app.home.openHistory()
        guard case .history(let history) = app.home.path.last, case .groups(let groups) = history.content else {
            Issue.record("no History")
            return
        }
        history.open(try #require(groups.first?.cards.first?.rows.first))
        guard case .sessionDetail(let detail) = app.home.path.last, case .loaded(let shown?) = detail.page else {
            Issue.record("no Session detail")
            return
        }
        #expect(detail.focus == nil)
        detail.open(try #require(shown.exercises.first { $0.id == "barbell-row" }))
        guard case .exercise(let exercise, nil) = app.home.path.last, case .loaded(let page) = exercise.page else {
            Issue.record("no Exercise detail")
            return
        }

        exercise.open(try #require(page.sessions.first))

        guard case .sessionDetail(let atExercise) = app.home.path.last else {
            Issue.record("no Session detail from Exercise detail")
            return
        }
        #expect(atExercise.focus == "barbell-row")
    }

    /// The Workout tab's Exercise detail opens a session at the exercise too.
    @Test func theWorkoutTabsExerciseDetailOpensASessionAtTheExercise() throws {
        let (app, _) = try finished()
        app.workout.viewCompletedSession()
        let detail = try #require(app.workout.details.last)
        guard case .loaded(let shown?) = detail.page else {
            Issue.record("no Session detail")
            return
        }
        detail.open(try #require(shown.exercises.first { $0.id == "barbell-row" }))
        guard case .exercise(let exercise, nil) = app.workout.path.last, case .loaded(let page) = exercise.page else {
            Issue.record("no Exercise detail")
            return
        }

        exercise.open(try #require(page.sessions.first))

        let atExercise = try #require(app.workout.details.last)
        #expect(atExercise.focus == "barbell-row")
        // Edit session's page and the page it comes back to open at the top: the exercise was where it opened, once.
        atExercise.startEditing()
        #expect(atExercise.focus == nil)
    }

    /// The bell reaches a Session detail on either path: a workout deleted elsewhere takes it off when next shown.
    @Test func aWorkoutDeletedElsewhereTakesItsPageOff() throws {
        let (app, id) = try finished()
        app.workout.viewCompletedSession()
        guard case .sessionDetail(let detail) = app.workout.path.last else {
            Issue.record("no Session detail")
            return
        }

        try fixture.store.deleteWorkout(id)
        detail.appear()

        #expect(app.workout.path.isEmpty)
    }

    /// Deleted from History while Workout complete still shows it: its View session pushes no empty page, and the
    /// tab comes back on today, with nothing left to show.
    @Test func viewingAWorkoutDeletedElsewherePushesNothing() throws {
        let (app, id) = try finished()
        try fixture.store.deleteWorkout(id)

        app.workout.viewCompletedSession()

        #expect(app.workout.path.isEmpty)
        #expect(app.workout.complete == nil)
    }

    @Test func aHistoryRowOfAWorkoutGonePushesNothing() throws {
        let (app, id) = try finished()
        app.home.openHistory()
        guard case .history(let history) = app.home.path.last, case .groups(let groups) = history.content else {
            Issue.record("no History")
            return
        }
        let row = try #require(groups.first?.cards.first?.rows.first)
        try fixture.store.deleteWorkout(id)

        history.open(row)

        #expect(app.home.path.count == 1)
    }

    /// The overview's session row of a workout done: it has its ✓ (and no "Today"), and opens that workout's Session detail, not the
    /// session's preview (Ben, 2026-12-01). A row of a session not done still opens its preview.
    @Test func theOverviewsRowOfADoneSessionOpensItsWorkout() throws {
        let (app, id) = try finished()
        app.home.refresh()
        app.home.openOverview()
        guard case .overview(let overview) = app.home.path.last else {
            Issue.record("no overview")
            return
        }
        let lines = try #require(overview.content.thisWeek)
        let done = try #require(lines.first { $0.workout != nil })
        let undone = try #require(lines.first { $0.workout == nil })

        #expect(done.workout == id)
        // Done today: its ✓ stands where "Today" would (APEX README: "✓ or Today").
        #expect(done.note == nil)
        overview.content.open(session: done.id)
        guard case .sessionDetail(let detail) = app.home.path.last else {
            Issue.record("no Session detail")
            return
        }
        #expect(detail.id == id)

        app.home.path.removeLast()
        overview.content.open(session: undone.id)
        guard case .session = app.home.path.last else {
            Issue.record("no session preview")
            return
        }
    }

    /// The tab's own History: a row pushes its Session detail over it, and a delete there leaves History open.
    @Test func theWorkoutTabsHistoryRowPushesOverIt() throws {
        let (app, id) = try finished()
        app.workout.done()
        app.workout.openHistory()
        let history = try #require(app.workout.history)
        guard case .groups(let groups) = history.content else {
            Issue.record("no rows")
            return
        }

        history.open(try #require(groups.first?.cards.first?.rows.first))
        #expect(app.workout.details.map(\.id) == [id])
        try #require(app.workout.details.last).confirmDelete()

        #expect(app.workout.details.isEmpty)
        #expect(app.workout.history === history)
    }
}
