import Core
import Foundation
import ScreenModels
import Store
import TestSupport
import Testing
import Training

/// Where the Program review opens and where it is left for (3c; plan 2026-12-03-program-review): Workout complete's
/// Done of the run's last session opens it over the app; ✕ lands on Home; View program summary on Home with the
/// run's summary pushed. The run is the sample Pillars from Monday 2026-08-03; its last session is Full Body ·
/// Volume on Saturday 2026-10-17.
struct ProgramReviewWiringTests {
    private let fixture: LiveFixture

    init() throws {
        fixture = try LiveFixture()
    }

    /// The last session finished through the Workout tab, every other one done before it: Done opens the review,
    /// the tab back on today under it.
    @Test func theLastSessionsDoneOpensTheReview() throws {
        let app = try finishedLastSession()

        app.workout.done()

        let review = try #require(app.review)
        #expect(review.opened == .finished)
        #expect(review.hasSummaryButton)
        #expect(app.workout.complete == nil)
    }

    /// Any other session's Done goes back to the tab, as it always has.
    @Test func anotherSessionsDoneOpensNothing() throws {
        let (app, live) = try fixture.started()
        live.confirmFinish()
        #expect(app.workout.complete != nil)

        app.workout.done()

        #expect(app.review == nil)
        #expect(app.workout.complete == nil)
    }

    /// ✕: the review closes on Home, Home's path emptied.
    @Test func closingLandsOnHome() throws {
        let app = try finishedLastSession()
        app.workout.done()
        app.home.openHistory()

        try #require(app.review).close()

        #expect(app.review == nil)
        #expect(app.selectedTab == .home)
        #expect(app.home.path.isEmpty)
    }

    /// View program summary: the review closes on Home with the run's summary pushed, so its Back lands on Home.
    @Test func viewProgramSummaryPushesTheRunsSummaryOnHome() throws {
        let app = try finishedLastSession()
        app.workout.done()

        try #require(app.review).viewSummary()

        #expect(app.review == nil)
        #expect(app.selectedTab == .home)
        guard case .summary(let summary) = app.home.path.first, app.home.path.count == 1,
            case .loaded(let report) = summary.page
        else {
            Issue.record("No summary on Home: \(app.home.path)")
            return
        }
        #expect(summary.title == "Pillars")
        #expect(report.top.done == 55)
    }

    // MARK: -

    /// Every session of the run done but the last; then, on its day, the last started and finished through the
    /// Workout tab, Workout complete showing.
    private func finishedLastSession() throws -> AppModel {
        let app = try fixture.app()
        let program = try Program.sample("pillars")
        let last = (week: program.weekCount, session: program.sessionsInOrder.last)
        for week in 1...program.weekCount {
            for session in program.sessionsInOrder where !(week == last.week && session == last.session) {
                try fixture.store.startWorkout(week: week, sessionID: session.id, at: fixture.clock.now, in: .gmt)
                try fixture.store.finishWorkout(at: fixture.clock.now.addingTimeInterval(3_000))
                fixture.clock.now = fixture.clock.now.addingTimeInterval(3_600)
            }
        }
        fixture.today.iso = "2026-10-17"
        app.refresh()
        app.workout.start()
        // Nothing logged: the skip sheet's Finish workout finishes it all the same.
        try #require(app.workout.live).confirmFinish()
        return app
    }
}
