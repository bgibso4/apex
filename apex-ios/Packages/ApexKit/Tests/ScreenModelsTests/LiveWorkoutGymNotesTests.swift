import ScreenModels
import Testing
import Training

/// What Ben asked for after his first workout in the gym (2026-12-01): the open card's name row closes it, and a way
/// to delete a workout, which moved from the done card to Session detail's ••• (segment 9).
struct LiveWorkoutGymNotesTests {
    private let fixture: LiveFixture

    init() throws {
        fixture = try LiveFixture()
    }

    private struct NotAWeek: Error {}

    /// A tap on the open card's name row closes it, and no card is open. A tap on a closed one's row opens it, and
    /// a close of a card not open leaves the open one as it is.
    @Test func theOpenCardsNameRowClosesIt() throws {
        let (_, live) = try fixture.started()

        live.close("weighted-pull-up")
        #expect(live.openExercise == nil)

        live.open("weighted-pull-up")
        live.close("plyo-push-up")
        #expect(live.openExercise == "weighted-pull-up")
    }

    /// Deleted from the done card's Session detail, the session is not done again: its card offers Start Workout,
    /// Home's day is no longer done, and the page has left the tab's path.
    @Test func deletingTheDoneWorkoutTakesTheSessionBack() throws {
        let (app, live) = try fixture.started()
        live.confirmFinish()
        app.workout.done()

        app.workout.viewShownSession()
        try #require(app.workout.details.last).confirmDelete()

        guard case .loaded(let content) = app.workout.content, case .week(let week) = content.body,
            case .loaded(.active(let run)) = app.home.program
        else { throw NotAWeek() }
        let today = fixture.today.day
        #expect(week.strip.first { $0.day == today }?.mark != .done)
        guard case .session(_, .start) = week.card else { throw NotAWeek() }
        #expect(run.week.first { $0.day == today }?.mark != .done)
        #expect(try fixture.store.finishedWorkouts().isEmpty)
        #expect(app.workout.path.isEmpty)
    }

    /// A delete that fails is said on Session detail, which stays, and the session stays done.
    @Test func aDeleteThatFailsIsSaid() throws {
        let failing = FailingStorage(fixture.store)
        let (app, live) = try fixture.started(failing)
        live.confirmFinish()
        app.workout.done()
        app.workout.viewShownSession()
        failing.failsWrites = true

        let detail = try #require(app.workout.details.last)
        detail.confirmDelete()

        #expect(detail.failure != nil)
        #expect(app.workout.path.count == 1)
        #expect(try fixture.store.finishedWorkouts().count == 1)
    }
}
