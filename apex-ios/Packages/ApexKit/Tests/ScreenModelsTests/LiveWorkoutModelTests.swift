import Core
import Foundation
import ScreenModels
import Store
import TestSupport
import Testing
import Training

/// The live workout, against the real store in memory: the Workout demo's Pillars, started on 2026-08-03, on
/// Thursday 2026-08-20, whose session is the demo's Upper Strength · Heavy Pull.
struct LiveWorkoutModelTests {
    private let store: Store
    private let bell = StorageBell()
    private let today = Today("2026-08-20")
    private let clock = Moment(1_787_234_400)  // 2026-08-20T14:00:00Z

    init() throws {
        store = try Store(.inMemory, bell: bell)
    }

    private struct NoWorkout: Error {}

    private func app(_ storage: (any AppStorage)? = nil) throws -> AppModel {
        try store.startRun(of: "pillars", on: try #require(Day(iso: "2026-08-03")))
        let today = today
        let clock = clock
        let programs = ProgramsModel(
            programs: Program.samples,
            storage: storage ?? store,
            today: { today.day },
            now: { clock.now },
            zone: { .gmt }
        )
        return AppModel(home: HomeModel(programs: programs), bell: bell)
    }

    /// The app opened again over the same store, as after a kill.
    private func reopen() -> AppModel {
        let today = today
        let clock = clock
        let programs = ProgramsModel(
            programs: Program.samples, storage: store, today: { today.day }, now: { clock.now }, zone: { .gmt })
        return AppModel(home: HomeModel(programs: programs))
    }

    private func started(_ storage: (any AppStorage)? = nil) throws -> (AppModel, LiveWorkoutModel) {
        let app = try app(storage)
        app.workout.start()
        return (app, try #require(app.workout.live))
    }

    @Test func noWorkoutRunsUntilOneIsStarted() throws {
        #expect(try app().workout.live == nil)
    }

    /// Start Workout: today's session starts now, the tab is the workout, on its first part, with the first
    /// exercise open and the clock from the start.
    @Test func startWorkoutStartsTodaysSession() throws {
        let (_, live) = try started()

        #expect(live.session.name == "Upper Strength · Heavy Pull")
        #expect(live.eyebrow == "Pillars · Week 3")
        #expect(live.parts == [.warmUp, .exercises, .postWorkout])
        #expect(live.part == .warmUp)
        #expect(live.openExercise == "weighted-pull-up")
        #expect(live.count == "0 of 6 exercises")
        #expect(live.record.startedAt == clock.now)
        #expect(try store.openWorkout()?.place?.week == 3)
    }

    /// Do this today: the picked day's session, started today; nothing moves.
    @Test func doThisTodayStartsThePickedSession() throws {
        let app = try app()
        guard case .loaded(let content) = app.workout.content, case .week(let week) = content.body else {
            throw NoWorkout()
        }
        let other = try #require(week.strip.first { $0.day != today.day && $0.mark != .none })
        app.workout.pick(other.day)

        app.workout.start()

        let live = try #require(app.workout.live)
        #expect(live.session.name != "Upper Strength · Heavy Pull")
        #expect(try store.openWorkout()?.place?.sessionID == live.session.id)
        #expect(try store.openWorkout()?.day == today.day)
    }

    /// A tick logs a set with its numbers; a second tick takes it back, numbers kept. A weighted set without a
    /// weight is left as it is (5A).
    @Test func aTickLogsASetAndTakesItBack() throws {
        let (app, live) = try started()
        // Another writer's change reaches the open workout through the bell, while the app lives.
        try store.saveSets(exerciseID: "barbell-row", [1: SetValues(pounds: 165, reps: 8)])
        #expect(app.workout.live === live)

        live.tick("barbell-row", set: 1)
        #expect(live.workout.exercises[1].rows[0].isLogged)
        #expect(live.workout.rest(at: clock.now)?.exerciseID == "barbell-row")

        live.tick("barbell-row", set: 1)
        #expect(!live.workout.exercises[1].rows[0].isLogged)
        #expect(live.workout.exercises[1].rows[0].values == SetValues(pounds: 165, reps: 8))

        live.tick("overhead-press", set: 1)
        #expect(!live.workout.exercises[2].rows[0].isLogged)
    }

    /// The last set of an exercise hands the card on to the next exercise not finished; a superset's member
    /// hands on to the next member.
    @Test func aFinishedExerciseHandsOnAndASupersetTakesTurns() throws {
        let (_, live) = try started()
        for number in 1...2 {
            live.tick("plyo-push-up", set: number)
            #expect(live.openExercise == "copenhagen-plank")
            // ▶ then ■: the plank is a timed set.
            live.tick("copenhagen-plank", set: number)
            live.tick("copenhagen-plank", set: number)
            #expect(live.openExercise == "plyo-push-up")
        }
        // The last round: each member stays open to be rated, then hands on (the live demo's superset).
        live.tick("plyo-push-up", set: 3)
        #expect(live.openExercise == "plyo-push-up")
        live.rate("plyo-push-up", rpe: 7)
        live.ratingLetGo("plyo-push-up")
        #expect(live.openExercise == "copenhagen-plank")
        // ▶ then ■: the plank is a timed set.
        live.tick("copenhagen-plank", set: 3)
        live.tick("copenhagen-plank", set: 3)
        #expect(live.openExercise == "copenhagen-plank")
        live.ratingLetGo("copenhagen-plank")
        #expect(live.openExercise == "copenhagen-plank")
        live.rate("copenhagen-plank", rpe: 8)
        live.ratingLetGo("copenhagen-plank")
        #expect(live.openExercise == "weighted-pull-up")
    }

    @Test func aProtocolIsTickedAndContinueTurnsBlue() throws {
        let (_, live) = try started()
        #expect(live.endButton(of: .warmUp) == .continue(isReady: false, left: 0))

        for row in live.protocols(of: .warmUp) { live.tick(protocol: row.name, of: .warmUp) }

        #expect(live.protocols(of: .warmUp).allSatisfy { $0.isTicked })
        #expect(live.endButton(of: .warmUp) == .continue(isReady: true, left: 0))
        live.continueOn()
        #expect(live.part == .exercises)
        #expect(live.endButton(of: .postWorkout) == .finish(.left(6)))
        // The count is its own words, drawn quieter after the title (the live demo's `afterLeft` span).
        #expect(live.endButton(of: .postWorkout).title == "Finish workout")
        #expect(live.endButton(of: .postWorkout).left == "· 6 left")
        #expect(live.endButton(of: .warmUp).left == nil)
        // The Exercises part's Continue says the same count (the live demo's `leftLabel`).
        #expect(live.endButton(of: .exercises) == .continue(isReady: false, left: 6))
        #expect(live.endButton(of: .exercises).title == "Continue")
        #expect(live.endButton(of: .exercises).left == "· 6 left")
    }

    /// Finish workout opens the skip sheet while an exercise has nothing logged; its Finish workout ends it.
    @Test func finishingAsksThenEndsTheWorkout() throws {
        let (app, live) = try started()

        live.askToFinish()
        #expect(live.isSkipping)
        live.confirmFinish()

        #expect(app.workout.live == nil)
        #expect(try store.finishedWorkouts().count == 1)
    }

    @Test func discardingRemovesTheWorkout() throws {
        let (app, live) = try started()
        live.tick("plyo-push-up", set: 1)

        live.askToDiscard()
        #expect(live.question == .discard)
        live.confirmDiscard()

        #expect(app.workout.live == nil)
        #expect(try store.openWorkout() == nil)
        #expect(try store.finishedWorkouts().isEmpty)
    }

    /// Leaving and coming back: a new app over the same store finds the workout as it was, and opens on it.
    @Test func aWorkoutInProgressIsFoundAgainAndTheAppOpensOnIt() throws {
        let (_, live) = try started()
        live.tick("plyo-push-up", set: 1)

        let again = reopen()

        #expect(again.selectedTab == .workout)
        #expect(again.workout.live?.workout.exercises[3].rows[0].isLogged == true)
    }

    /// Opened more than four hours after it started, it asks; Finish as it is ends at the last set logged.
    @Test func anOldWorkoutAsksAndFinishesAsItIs() throws {
        let (_, live) = try started()
        live.tick("plyo-push-up", set: 1)
        clock.now = clock.now.addingTimeInterval(5 * 60 * 60)

        let reopened = try #require(reopen().workout.live)
        #expect(reopened.question == .stale)
        reopened.finishAsItIs()

        #expect(try store.finishedWorkouts().first?.finishedAt == Date(timeIntervalSince1970: 1_787_234_400))
    }

    /// A write that fails is said, and nothing changes.
    @Test func aFailedWriteIsSaid() throws {
        let failing = FailingStorage(store)
        let (_, live) = try started(failing)
        failing.failsWrites = true

        live.tick("plyo-push-up", set: 1)

        #expect(live.failure != nil)
        #expect(live.failureTitle == "Could not log the set")
        #expect(!live.workout.exercises[3].rows[0].isLogged)
    }

    /// The bell: a write made by the live workout reaches Home without either knowing the other.
    @Test func aFinishedWorkoutReachesHome() throws {
        let (app, live) = try started()

        live.confirmFinish()

        guard case .loaded(.active(let run)) = app.home.program else { throw NoWorkout() }
        #expect(run.week.first { $0.day == today.day }?.mark == .done)
    }

    /// Finished today: the tab's day is done, its card says so with when and how long, and Do this today is gone.
    @Test func aFinishedSessionIsDoneOnTheTab() throws {
        let (app, live) = try started()
        clock.now = clock.now.addingTimeInterval(83 * 60)
        live.confirmFinish()

        guard case .loaded(let content) = app.workout.content, case .week(let week) = content.body else {
            throw NoWorkout()
        }
        #expect(week.strip.first { $0.day == today.day }?.mark == .done)
        #expect(
            week.card
                == .done(
                    SessionCard(
                        eyebrow: "Today · Thursday, Aug 20 · Done",
                        title: "Upper Strength · Heavy Pull",
                        line: "6 exercises · 2:00\u{202F}PM · 1 h 23 m")))
    }

    /// The two meanings (APEX README, Week circles): a session of a day behind today, done today, ticks its own
    /// day on the tab and today on Home; on Home its own day stays not logged.
    @Test func aSessionDoneOnAnotherDayTicksItsDayOnTheTabAndTodayOnHome() throws {
        let app = try app()
        guard case .loaded(let content) = app.workout.content, case .week(let week) = content.body else {
            throw NoWorkout()
        }
        let missed = try #require(week.strip.first { $0.mark == .notLogged })
        app.workout.pick(missed.day)
        app.workout.start()
        try #require(app.workout.live).confirmFinish()

        guard case .loaded(let after) = app.workout.content, case .week(let tab) = after.body,
            case .loaded(.active(let home)) = app.home.program
        else { throw NoWorkout() }
        #expect(tab.strip.first { $0.day == missed.day }?.mark == .done)
        #expect(tab.strip.first { $0.day == today.day }?.mark == .today)
        #expect(home.week.first { $0.day == missed.day }?.mark == .notLogged)
        #expect(home.week.first { $0.day == today.day }?.mark == .done)
        app.workout.pick(missed.day)
        guard case .loaded(let picked) = app.workout.content, case .week(let card) = picked.body,
            case .done(let done) = card.card
        else { throw NoWorkout() }
        #expect(done.eyebrow.hasSuffix("· Done Thu, Aug 20"))
    }

    /// An app left open overnight asks when it reads again on coming back; answered Resume, it asks no more
    /// (the review, I6).
    @Test func anOldWorkoutAsksWhenTheAppComesBackAndOnlyUntilResumed() throws {
        let (app, live) = try started()
        clock.now = clock.now.addingTimeInterval(5 * 60 * 60)

        app.refresh()
        #expect(live.question == .stale)
        live.resume()
        app.refresh()
        #expect(live.question == nil)
    }

    /// The tab's strip and its day card read one rule: a session not done behind today is not logged, even when
    /// another session was done that date (the review, I5).
    @Test func aDayWhoseSessionIsNotDoneIsNotLoggedOnTheTabWhateverElseWasDoneThatDate() throws {
        let app = try app()
        guard case .loaded(let content) = app.workout.content, case .week(let week) = content.body else {
            throw NoWorkout()
        }
        let missed = try #require(week.strip.first { $0.mark == .notLogged })
        let ahead = try #require(week.strip.first { $0.mark == .planned })
        // On the missed day's date, the session of a day ahead is done (Do this today, back then).
        let then = clock.now.addingTimeInterval(-Double(today.day.days(since: missed.day)) * 86_400)
        let aheadID = try #require(sessionID(on: ahead.day, in: week))
        try store.startWorkout(week: 3, sessionID: aheadID, at: then, in: .gmt)
        try store.finishWorkout(at: clock.now)
        app.refresh()

        app.workout.pick(missed.day)
        guard case .loaded(let after) = app.workout.content, case .week(let tab) = after.body,
            case .session(let card, _) = tab.card
        else { throw NoWorkout() }
        #expect(tab.strip.first { $0.day == missed.day }?.mark == .notLogged)
        #expect(card.eyebrow.hasSuffix("· Not logged"))
    }

    private func sessionID(on day: Day, in week: WorkoutWeek) -> String? {
        Program.samples.first { $0.id == "pillars" }?.sessions.first { $0.weekday == day.weekday }?.id
    }
}

/// A moment a test moves.
final class Moment {
    var now: Date

    init(_ seconds: TimeInterval) {
        now = Date(timeIntervalSince1970: seconds)
    }
}
