import Core
import ScreenModels
import Store
import TestSupport
import Testing
import Training

/// The Workout tab when it shows one card and no day (no program, a paused run, a run past its last week), what
/// its card's button does through the app, and what it shows of a read that failed.
struct WorkoutCardTests {
    private let store: Store
    private let today = Today("2026-08-20")

    init() throws {
        store = try Store(.inMemory)
    }

    private struct NotACard: Error {}

    private func day(_ iso: String) throws -> Day {
        try #require(Day(iso: iso))
    }

    private func app(storage: (any AppStorage)? = nil) -> AppModel {
        let today = today
        let programs = ProgramsModel(programs: Program.samples, storage: storage ?? store) { today.day }
        return AppModel(home: HomeModel(programs: programs))
    }

    /// What the tab shows when it shows one card.
    private struct Shown {
        let card: ActionCard
        let action: WorkoutAction
        let subheader: String?
    }

    private func card(of model: WorkoutModel) throws -> Shown {
        guard case .loaded(let content) = model.content, case .card(let card, let action) = content.body else {
            throw NotACard()
        }
        return Shown(card: card, action: action, subheader: content.subheader)
    }

    /// With no program the tab is Home's No Active Program card (workout-decisions turn 9g), naming what ended.
    @Test func withNoProgramTheTabIsHomesCard() throws {
        #expect(try card(of: app().workout).card == .noProgram(eyebrow: nil))

        try store.startRun(of: "pillars", on: try day("2026-08-03"))
        try store.endRun(on: try day("2026-08-20"))
        let ended = try card(of: app().workout)

        #expect(ended.card == .noProgram(eyebrow: "Pillars ended Aug 20"))
        #expect(ended.action == .choosePrograms)
        #expect(ended.subheader == nil)
    }

    /// Review focus: while the run is paused nothing is due, whatever the day: the tab shows Home's paused card
    /// and no strip, never a day worked out as if the pause ended today.
    @Test func aPausedRunShowsThePausedCardOnALaterDay() throws {
        try store.startRun(of: "pillars", on: try day("2026-08-03"))
        try store.pauseRun(on: try day("2026-08-20"))
        today.iso = "2026-08-27"

        let paused = try card(of: app().workout)

        #expect(paused.subheader == "Pillars · Week 3 of 11 · Paused")
        #expect(paused.card.title == "Since Thu, Aug 20")
        #expect(paused.card.line == "Next: Upper Strength · Heavy Pull")
        #expect(paused.card.primary == "Resume program")
        #expect(paused.action == .resume)
    }

    @Test func pastItsLastWeekTheTabShowsUpNext() throws {
        try store.startRun(of: "pillars", on: try day("2026-08-03"))
        today.iso = "2026-10-19"

        let finished = try card(of: app().workout)

        #expect(finished.subheader == "Pillars · Complete")
        #expect(finished.card.title == "Pick your next program")
        #expect(finished.action == .choosePrograms)
    }

    /// A read that fails is the failure, never "no program" and never a week.
    @Test func aFailedReadIsShownAsTheFailure() throws {
        try store.startRun(of: "pillars", on: try day("2026-08-03"))

        let workout = app(storage: FailingStorage(store, failsReads: true)).workout

        #expect(workout.content == .failed(StorageFailure(reason: "Failed()")))
    }

    /// Review: the est. 1RMs are the one read the tab makes itself. When it fails while the run's read works, the
    /// week is the failure, never rows whose main lifts have lost their weights.
    @Test func aFailedReadOfTheMaxesIsTheFailureWhereTheWeekWouldBe() throws {
        try store.startRun(of: "pillars", on: try day("2026-08-03"))
        let storage = FailingStorage(store)
        storage.failsMaxesRead = true

        let workout = app(storage: storage).workout

        #expect(workout.content == .failed(StorageFailure(reason: "Failed()")))
    }

    /// The cards that show no day read no est. 1RM, so a failed read of those takes neither away: Resume stays
    /// within reach on the tab as it does on Home, and no program is still no program.
    @Test func aFailedReadOfTheMaxesLeavesTheCardsThatNeedNone() throws {
        let storage = FailingStorage(store)
        storage.failsMaxesRead = true
        #expect(try card(of: app(storage: storage).workout).action == .choosePrograms)

        try store.startRun(of: "pillars", on: try day("2026-08-03"))
        try store.pauseRun(on: try day("2026-08-20"))

        #expect(try card(of: app(storage: storage).workout).action == .resume)
    }

    /// Second review: Up next reads no est. 1RM either, so a failed read of those leaves a finished run its way to
    /// Programs.
    @Test func aFailedReadOfTheMaxesLeavesUpNext() throws {
        try store.startRun(of: "pillars", on: try day("2026-08-03"))
        today.iso = "2026-10-19"
        let storage = FailingStorage(store)
        storage.failsMaxesRead = true

        let finished = try card(of: app(storage: storage).workout)

        #expect(finished.card.title == "Pick your next program")
        #expect(finished.action == .choosePrograms)
    }

    /// Second review: a program with no weeks plans nothing, and counting its weeks must never trap. Its run is
    /// past its last week from its first day.
    @Test func aProgramWithNoWeeksPlansNothingAndDoesNotTrap() throws {
        let empty = Program(
            id: "empty",
            name: "Empty",
            goal: "General",
            level: "Beginner",
            line: "Nothing yet.",
            blocks: [],
            weekStart: .sunday,
            sessions: []
        )
        try store.startRun(of: "empty", on: try day("2026-08-20"))
        let today = today

        let app = AppModel(home: HomeModel(programs: ProgramsModel(programs: [empty], storage: store) { today.day }))

        #expect(try card(of: app.workout).action == .choosePrograms)
    }

    /// Review focus: after Change schedule the strip opens on the chosen weekday and rings the run's days, as
    /// Home's This week does: the two tabs are of one read.
    @Test func afterAChangedWeekTheStripFollowsTheRun() throws {
        try store.startRun(of: "pillars", on: try day("2026-08-03"))
        try store.chooseWeekStart(.wednesday, on: try day("2026-08-20"))
        let app = app()

        guard case .loaded(let content) = app.workout.content, case .week(let week) = content.body,
            case .loaded(.active(let home)) = app.home.program
        else {
            Issue.record("The tab does not show a week: \(app.workout.content)")
            return
        }
        #expect(week.strip.map(\.letter) == ["W", "T", "F", "S", "S", "M", "T"])
        #expect(week.strip.first?.number == "19")
        #expect(week.strip == home.week)
    }

    // MARK: Through the app

    /// Home's Preview session opens the Workout tab on today, whatever day was picked there, and starts nothing.
    @Test func homesPreviewLandsOnToday() throws {
        try store.startRun(of: "pillars", on: try day("2026-08-03"))
        let app = app()
        app.workout.pick(try day("2026-08-21"))
        guard case .loaded(.active(let home)) = app.home.program else {
            Issue.record("Home does not show the run")
            return
        }

        app.home.secondary(of: home.today)

        #expect(app.selectedTab == .workout)
        #expect(try store.openWorkout() == nil)
        #expect(app.workout.live == nil)
        guard case .loaded(let content) = app.workout.content, case .week(let week) = content.body else {
            Issue.record("The tab does not show a week: \(app.workout.content)")
            return
        }
        #expect(week.picked == today.day)
    }

    /// Home's Start Workout starts today's session (Ben, 2026-12-03, on the phone: "if you press start workout, it
    /// should just start the workout"), as the Workout tab's Start Workout does on today, whatever day was picked
    /// there; the tab is then the live workout.
    @Test func homesStartWorkoutStartsTodaysSession() throws {
        try store.startRun(of: "pillars", on: try day("2026-08-03"))
        let appModel = app()
        appModel.workout.pick(try day("2026-08-21"))
        guard case .loaded(.active(let shown)) = appModel.home.program else {
            Issue.record("Home does not show the run")
            return
        }

        appModel.home.primary(of: shown.today)

        // The same run on another store, started from the Workout tab on today.
        let tabs = try Store(.inMemory)
        try tabs.startRun(of: "pillars", on: try day("2026-08-03"))
        let fromTheTab = app(storage: tabs)
        fromTheTab.workout.showToday()
        fromTheTab.workout.start()

        let started = try #require(try store.openWorkout())
        let expected = try #require(try tabs.openWorkout())
        #expect(started.sessionID == expected.sessionID)
        #expect(started.week == expected.week)
        #expect(appModel.selectedTab == .workout)
        #expect(appModel.workout.live != nil)
    }

    /// Home's Start Workout whose write fails says so on the Workout tab, where it lands, and starts nothing.
    @Test func homesStartWorkoutThatCannotBeWrittenIsSaidOnTheTab() throws {
        try store.startRun(of: "pillars", on: try day("2026-08-03"))
        let appModel = app(storage: FailingStorage(store, failsWrites: true))
        guard case .loaded(.active(let shown)) = appModel.home.program else {
            Issue.record("Home does not show the run")
            return
        }

        appModel.home.primary(of: shown.today)

        #expect(appModel.selectedTab == .workout)
        #expect(appModel.workout.failure != nil)
        #expect(appModel.workout.live == nil)
        #expect(try store.openWorkout() == nil)
    }

    /// Programs is pushed over Home: the tab's Choose a program goes there.
    @Test func chooseAProgramOpensProgramsOnHome() throws {
        let app = app()
        // A screen left open over Home is replaced, never stacked on.
        app.home.open(program: "summit")
        #expect(app.home.path.count == 1)
        app.selectedTab = .workout

        app.workout.act(try card(of: app.workout).action)

        #expect(app.selectedTab == .home)
        #expect(app.home.path == [.programs])
    }

    /// The tab's Resume program is Home's write, on the day of the tap: the run is resumed and the tab shows its
    /// week again.
    @Test func resumeFromTheTabResumesTheRun() throws {
        try store.startRun(of: "pillars", on: try day("2026-08-03"))
        try store.pauseRun(on: try day("2026-08-20"))
        let app = app()
        app.selectedTab = .workout

        app.workout.act(try card(of: app.workout).action)

        #expect(try store.currentRun()?.pauses.first?.resumedOn == today.day)
        #expect(app.selectedTab == .workout)
        guard case .loaded(let content) = app.workout.content, case .week = content.body else {
            Issue.record("The tab does not show the week after Resume: \(app.workout.content)")
            return
        }
        #expect(app.home.failure == nil)
    }

    /// A Resume that fails is held for the app to say, and the paused card stays.
    @Test func aResumeThatFailsIsHeldAndTheCardStays() throws {
        try store.startRun(of: "pillars", on: try day("2026-08-03"))
        try store.pauseRun(on: try day("2026-08-20"))
        let storage = FailingStorage(store)
        let app = app(storage: storage)
        storage.failsWrites = true

        app.workout.act(.resume)

        #expect(app.home.failure == StorageFailure(reason: "Failed()"))
        #expect(app.home.failureTitle == "Could not resume Pillars")
        #expect(try card(of: app.workout).action == .resume)
    }

    /// The tab reads again when it appears: the read is the app's, one for every tab.
    @Test func appearingReadsAgain() throws {
        let app = app()
        #expect(try card(of: app.workout).action == .choosePrograms)
        try store.startRun(of: "pillars", on: try day("2026-08-03"))

        app.workout.appeared()

        guard case .loaded(let content) = app.workout.content, case .week = content.body else {
            Issue.record("The tab still shows what it read before: \(app.workout.content)")
            return
        }
        #expect(content.subheader == "Pillars · Week 3 of 11 · Hypertrophy")
    }
}
