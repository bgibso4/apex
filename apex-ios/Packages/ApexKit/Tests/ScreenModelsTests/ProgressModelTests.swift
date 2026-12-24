import Core
import Foundation
import ScreenModels
import Store
import TestSupport
import Testing
import Training

/// The Progress tab's page (design/export/app/progress.dc.html; progress-decisions, the Locked table; plan
/// 2026-12-02-progress). The run is the sample Pillars from Monday 2026-08-03, five sessions a week, seen on
/// Thursday 2026-08-20 unless a test says otherwise; its squat session has three warm-up protocols and two after.
struct ProgressModelTests: ProgressTesting {
    let fixture: LiveFixture

    init() throws {
        fixture = try LiveFixture()
        try fixture.store.startRun(of: "pillars", on: day("2026-08-03"))
    }

    // MARK: - The period

    /// 6M is the chip first shown (turn 7), on its latest page.
    @Test func itOpensOnTheLatestSixMonths() throws {
        try squat(week: 1, on: "2026-08-03", 300)
        let model = model()

        #expect(model.chip == .sixMonths)
        // A page never begins before the first workout, as the demo's last pages ("Jun ’25 – Nov ’25").
        #expect(try page(model).label == "Aug 3 – Aug 20")
        #expect(try page(model).dates == nil)
        #expect(try page(model).canGoBack == false)
        #expect(try page(model).canGoForward == false)
    }

    /// The arrows page back to the first workout and forward to today, and stop there; a chip picked returns to
    /// its latest page.
    @Test func theArrowsPageThroughAChipsPeriods() throws {
        try fixture.store.endRun(on: day("2026-08-03"))
        try fixture.store.startRun(of: "foundations", on: day("2026-01-05"))
        fixture.clock.now = try #require(ISO8601DateFormatter().date(from: "2026-01-05T12:00:00Z"))
        try fixture.store.startWorkout(week: 1, sessionID: "session-1", at: fixture.clock.now, in: .gmt)
        try fixture.store.finishWorkout(at: fixture.clock.now.addingTimeInterval(3600))
        try fixture.store.endRun(on: day("2026-08-02"))
        try fixture.store.startRun(of: "pillars", on: day("2026-08-03"))
        try squat(week: 1, on: "2026-08-03", 300)
        let model = model()

        model.forward()
        #expect(try page(model).label == "Feb 19 – Aug 20")
        // An arrow with nowhere to go turns nothing: the page slides in only on a turn (motion 23a).
        #expect(model.turns == PeriodTurns())
        model.back()
        #expect(try page(model).label == "Jan 5 – Feb 18")
        #expect(try page(model).canGoBack == false)
        #expect(try page(model).canGoForward)
        #expect(model.turns == PeriodTurns(count: 1, lastWentBack: true))
        model.back()
        #expect(try page(model).label == "Jan 5 – Feb 18")
        #expect(model.turns.count == 1)
        model.forward()
        #expect(model.turns == PeriodTurns(count: 2, lastWentBack: false))
        model.back()

        model.pick(.program)
        #expect(try page(model).label == "Pillars")
        #expect(try page(model).dates == "Aug 3 – Aug 20")
        model.back()
        #expect(try page(model).label == "Foundations")
        #expect(try page(model).dates == "Jan 5 – Aug 2")
        model.pick(.sixMonths)
        #expect(try page(model).label == "Feb 19 – Aug 20")
    }

    // MARK: - The hero and the lifts

    /// Strength has nothing before the page to compare with; Consistency is two of the thirteen sessions dated up
    /// to today; Protocols eight ticked of the ten the two sessions held.
    @Test func theHeroIsStrengthConsistencyAndProtocols() throws {
        try squat(week: 1, on: "2026-08-03", 300, ticks: 5)
        try squat(week: 2, on: "2026-08-10", 310, ticks: 3)

        #expect(
            try page(model()).hero == [
                Stat(value: "–", label: "Strength"), Stat(value: "15%", label: "Consistency"),
                Stat(value: "80%", label: "Protocols"),
            ])
    }

    /// The program's main lifts, each with the mean of its best three sessions (300 × 5 is 350, 310 × 5 is 361.7),
    /// a lift not trained "–"; with a year behind it, the change against the best three before the page.
    @Test func theTilesAreTheProgramsMainLifts() throws {
        try squat(week: 1, on: "2026-08-03", 300)
        try squat(week: 2, on: "2026-08-10", 310)

        let lifts = try page(model()).lifts

        #expect(lifts.map(\.name) == ["Back Squat", "Bench Press", "Trap Bar Deadlift", "Weighted Pull-up"])
        #expect(lifts.map(\.value) == ["356", "–", "–", "–"])
        #expect(lifts.allSatisfy { $0.change == nil })
        #expect(lifts[0].line.points.count == 2)
        #expect(lifts[1].line.points.isEmpty)
    }

    /// The hero's Strength is the mean of the tiles' changes that exist: here the squat's alone.
    @Test func strengthIsTheMeanOfTheLiftsChanges() throws {
        try squat(week: 1, on: "2026-08-03", 300)
        try squat(week: 2, on: "2026-08-10", 330)
        fixture.today.iso = "2027-03-01"
        try squat(week: 3, on: "2027-02-22", 363)
        let model = model()

        // 363 × 5 is 423.5 against the mean of 350 and 385, 367.5: up 15.2%.
        #expect(try page(model).lifts.first?.change == PercentChange(text: "+15%", isGain: true))
        #expect(try page(model).hero.first == Stat(value: "+15%", label: "Strength"))
    }

    /// Review focus 2: nothing of a run is due after the day it ended. Ended Wednesday Aug 12 with one session done,
    /// seven were dated by then.
    @Test func nothingIsDueAfterARunEnded() throws {
        try squat(week: 1, on: "2026-08-03", 300)
        try fixture.store.endRun(on: day("2026-08-12"))

        #expect(try page(model()).hero[1] == Stat(value: "14%", label: "Consistency"))
    }

    /// A session done ahead of its day counts as due and done: week 3's squat on Friday Aug 14, with nine others
    /// dated by then (Monday, Tuesday, Thursday, Friday and Saturday are Pillars' days).
    @Test func aSessionDoneAheadOfItsDayCounts() throws {
        fixture.today.iso = "2026-08-14"
        try squat(week: 3, on: "2026-08-14", 300)

        #expect(try page(model()).hero[1] == Stat(value: "10%", label: "Consistency"))
    }

    /// All plots the best of each month (Locked "Training charts"), where 6M plots every session.
    @Test func allPlotsTheBestOfEachMonth() throws {
        try squat(week: 1, on: "2026-08-03", 300)
        try squat(week: 2, on: "2026-08-10", 310)
        let model = model()

        #expect(try page(model).lifts[0].line.points.count == 2)
        model.pick(.all)
        #expect(try page(model).label == "Aug 3 – Aug 20")
        #expect(try page(model).lifts[0].line.points.count == 1)
        #expect(try page(model).canGoBack == false)
    }

    /// A run ends on the day the next starts, so that day is in both runs' days: a program's page is its own
    /// run's workouts, told by what they are. Pillars from Aug 3 with a squat that day, then again from Aug 10
    /// with a heavier one that day.
    @Test func aProgramsPageIsItsOwnRunsWorkouts() throws {
        try squat(week: 1, on: "2026-08-03", 300)
        fixture.today.iso = "2026-08-10"
        try fixture.store.startRun(of: "pillars", on: day("2026-08-10"))
        try squat(week: 1, on: "2026-08-10", 350)
        fixture.today.iso = "2026-08-20"
        let model = model()
        model.pick(.program)

        // The run the app is on: its own squat, against the same block of the run before, through as many days.
        #expect(try page(model).lifts[0].value == "408")
        #expect(try page(model).lifts[0].change?.text == "+17%")
        #expect(try page(model).records.count == 1)
        model.back()
        // The run before: Aug 3 to Aug 10, without the squat of the run that started on its last day.
        #expect(try page(model).dates == "Aug 3 – Aug 10")
        #expect(try page(model).lifts[0].value == "350")
        // A lift's first workout sets no record, and the later run's is not this page's.
        #expect(try page(model).records.isEmpty)
        // Its last day counts as due, as the Program summary's Missed counts it: one done of six dated by then.
        #expect(try page(model).hero[1] == Stat(value: "17%", label: "Consistency"))
        // A week that only opens on the day the next run started was not reached.
        #expect(try page(model).training.note == "1 week")
    }

    /// Launching the app does not pay for History's read: there is no page until the tab is first shown.
    @Test func nothingIsReadUntilTheTabIsShown() throws {
        try squat(week: 1, on: "2026-08-03", 300)
        let model = home().programs.progress()

        #expect(model.page == nil)
        model.pick(.all)
        model.back()
        #expect(model.page == nil)
        model.appear()
        #expect(try page(model).label == "Aug 3 – Aug 20")
    }

    // MARK: - Recent PRs

    /// A Recent PRs row opens the workout that set it: its Session detail, pushed on Progress's path (Ben,
    /// 2026-12-02: "are we supposed to be able to on the progress screen be able to click the PR to take to that
    /// workout? ... It's not working though").
    @Test func aRecentRecordOpensItsWorkout() throws {
        try squat(week: 1, on: "2026-08-03", 300)
        try squat(week: 2, on: "2026-08-10", 310)
        let progress = AppModel(home: home()).progress
        progress.appear()

        progress.open(try #require(try page(progress).records.first))

        guard case .sessionDetail(let detail) = progress.path.last else {
            Issue.record("No Session detail was pushed: \(progress.path)")
            return
        }
        guard case .loaded(let shown?) = detail.page else {
            Issue.record("Session detail shows nothing: \(detail.page)")
            return
        }
        #expect(shown.title == "Mon, Aug 10")
        // A Recent PRs row opens the workout at its top.
        #expect(detail.focus == nil)
    }

    /// A session row on a lift's Exercise detail opens its Session detail at that exercise: "already scrolled to the
    /// exercise. No highlight on arrival: position is the cue" (APEX README, Exercise detail; audit row 10).
    @Test func aSessionRowOfExerciseDetailOpensSessionDetailAtTheExercise() throws {
        try squat(week: 1, on: "2026-08-03", 300)
        let progress = AppModel(home: home()).progress
        progress.appear()
        progress.open(try #require(try page(progress).lifts.first { $0.name == "Back Squat" }))
        guard case .exercise(let exercise, nil) = progress.path.last, case .loaded(let shown) = exercise.page else {
            Issue.record("No Exercise detail was pushed: \(progress.path)")
            return
        }

        exercise.open(try #require(shown.sessions.first))

        guard case .sessionDetail(let detail) = progress.path.last else {
            Issue.record("No Session detail was pushed: \(progress.path)")
            return
        }
        #expect(detail.focus == "back-squat")
    }

    /// On Progress's path, Session detail's exercise card opens its Exercise detail there too (follow-up 2 of the
    /// 2026-12-02 export).
    @Test func aRecentRecordsSessionOpensItsExerciseDetailOnProgress() throws {
        try squat(week: 1, on: "2026-08-03", 300)
        try squat(week: 2, on: "2026-08-10", 310)
        let progress = AppModel(home: home()).progress
        progress.appear()
        progress.open(try #require(try page(progress).records.first))
        guard case .sessionDetail(let detail) = progress.path.last, case .loaded(let shown?) = detail.page else {
            Issue.record("No Session detail was pushed: \(progress.path)")
            return
        }

        detail.open(try #require(shown.exercises.first))

        guard case .exercise(let exercise, nil) = progress.path.last else {
            Issue.record("No Exercise detail on Progress's path: \(progress.path)")
            return
        }
        #expect(exercise.title == "Back Squat")
    }

    /// Every PR of the page's workouts, the newest first, by the day it was set: today, a weekday within the week,
    /// else the date. Three shown; the foot opens the rest in place and closes them, and a new page closes them.
    @Test func recentRecordsAreThePagesPRsNewestFirst() throws {
        for (week, iso) in ["2026-08-03", "2026-08-10", "2026-08-17", "2026-08-24", "2026-08-31"].enumerated() {
            try squat(week: week + 1, on: iso, 300 + Double(week) * 10)
        }
        fixture.today.iso = "2026-09-02"
        let model = model()

        #expect(
            try page(model).records.map(\.line) == [
                "Est. 1RM · Mon", "Est. 1RM · Aug 24", "Est. 1RM · Aug 17", "Est. 1RM · Aug 10",
            ])
        #expect(try page(model).records.first?.name == "Back Squat")
        // 340 × 5: 340 × 35 ÷ 30.
        #expect(try page(model).records.first?.value == "397 lb")
        #expect(model.shownRecords.count == 3)
        #expect(model.recordsFoot == "Show all 4")
        #expect(model.recordsHeader == nil)
        #expect(model.recordsOpen == false)

        model.toggleRecords()
        #expect(model.shownRecords.count == 4)
        #expect(model.recordsFoot == "Show fewer")
        #expect(model.recordsHeader == "Show fewer")

        model.pick(.year)
        #expect(model.recordsOpen == false)
    }

    @Test func threeRecordsOrFewerHaveNoFoot() throws {
        try squat(week: 1, on: "2026-08-03", 300)
        try squat(week: 2, on: "2026-08-10", 310)

        fixture.today.iso = "2026-08-10"

        #expect(model().shownRecords.map(\.line) == ["Est. 1RM · Today"])
        #expect(model().recordsFoot == nil)
    }

    // MARK: - The read

    /// With nothing done every number is "–", the program's lifts have no line, and there is no chart to draw.
    @Test func withNothingDoneThePageIsDashes() throws {
        let page = try page(model())

        #expect(page.hero.map(\.value) == ["–", "0%", "–"])
        #expect(page.lifts.map(\.value) == ["–", "–", "–", "–"])
        #expect(page.records.isEmpty)
        #expect(page.training.tiles.map(\.value) == ["–", "–", "–", "–"])
        #expect(page.exercises.hasSuffix("exercises · history, records, how-to"))
    }

    /// The row into All exercises counts every built-in it lists: the library of 171 and what the programs hold.
    @Test func theExercisesRowCountsTheWholeLibrary() throws {
        let page = try page(model())
        let builtIn = ExerciseCatalog(programs: Program.samples, stored: StoredExercises()).exercises.count
        #expect(builtIn >= 171)
        #expect(page.exercises == "\(builtIn) exercises · history, records, how-to")
    }

    @Test func aReadThatFailsIsShownAsAFailure() throws {
        let storage = FailingStorage(fixture.store)
        storage.failsHistoryRead = true

        guard case .failed = model(storage).page else {
            Issue.record("A failed read was passed off as a page")
            return
        }
    }

    /// The app's read reaches the tab at once while it is the one he is on: the day may have changed under it.
    @Test func theAppsReadReachesTheTabHeIsOn() throws {
        let app = try fixture.app()
        app.selectedTab = .progress
        try squat(week: 1, on: "2026-08-03", 300)

        app.refresh()

        guard case .loaded(let page)? = app.progress.page else {
            Issue.record("No page: \(String(describing: app.progress.page))")
            return
        }
        #expect(page.lifts.first?.value == "350")
    }

    /// A write is read when the tab is next shown, never before.
    @Test func itReadsAgainWhenShownAfterStorageChanged() throws {
        let model = model()
        try squat(week: 1, on: "2026-08-03", 300)

        model.appear()
        #expect(try page(model).lifts.first?.value == "–")
        model.storageChanged()
        model.appear()
        #expect(try page(model).lifts.first?.value == "350")
    }
}
