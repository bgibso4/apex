import Core
import Foundation
import ScreenModels
import Store
import TestSupport
import Testing
import Training

/// Exercise detail (design/export/app/exercise.dc.html; exercise-detail-notes; plan 2026-12-02-exercise-detail):
/// one read, History's and the run as Home has it, and the period the chips and arrows pick. The run is the sample
/// Pillars from Monday 2026-08-03, seen on Thursday 2026-08-20; every squat set is `pounds` × 5.
struct ExerciseDetailModelTests: ProgressTesting {
    let fixture: LiveFixture

    init() throws {
        fixture = try LiveFixture()
        try fixture.store.startRun(of: "pillars", on: day("2026-08-03"))
    }

    private func squat() throws -> Exercise {
        try #require(try Program.sample("pillars").mainLifts.first { $0.lift.id == "back-squat" }?.lift)
    }

    private func detail(_ exercise: Exercise, _ storage: (any AppStorage)? = nil) -> ExerciseDetailModel {
        home(storage).programs.exerciseDetail(of: exercise)
    }

    private func page(_ model: ExerciseDetailModel) throws -> ExerciseDetailPage {
        guard case .loaded(let page) = model.page else { throw NoPage(page: "\(model.page)") }
        return page
    }

    /// Three squat sessions: est. 1RMs 350, 361.7 and 373.3 (Epley: × 35 / 30).
    private func threeWeeks() throws {
        try squat(week: 1, on: "2026-08-03", 300, rpe: 7)
        try squat(week: 2, on: "2026-08-10", 310, rpe: 8)
        try squat(week: 3, on: "2026-08-17", 320, rpe: 8)
    }

    /// The title is the name, and the line under it the body parts it trains and its equipment.
    @Test func itIsTitledTheExercise() throws {
        let model = detail(try squat())

        #expect(model.title == "Back Squat")
        #expect(model.subheader == "Legs · Barbell")
    }

    /// 6M first, on its latest page; Now is the mean of the best three sessions, Best the best session's with its
    /// day; nothing before the page, no change.
    @Test func itOpensOnSixMonthsWithNowAndBest() throws {
        try threeWeeks()
        let page = try page(detail(try squat()))

        #expect(detail(try squat()).chip == .sixMonths)
        #expect(page.label == "Aug 3 – Aug 20")
        #expect(page.now == "362")
        #expect(page.best == "373 · Aug 17")
        #expect(page.change == nil)
        #expect(page.isMainLift)
        #expect(page.weight == nil)
    }

    /// The sessions newest first, and the records that stand.
    @Test func itListsTheSessionsAndRecords() throws {
        try threeWeeks()
        let page = try page(detail(try squat()))

        #expect(page.sessions.map(\.dayOfMonth) == ["17", "10", "3"])
        #expect(page.sessions.first?.number(isMainLift: true) == "373")
        #expect(page.records.standing.map(\.pounds) == [320])
    }

    /// The Sessions page: a card a month, the newest first.
    @Test func theSessionsPageIsByMonth() throws {
        // Week 4's session, dated a week before the run began: only its day matters here, and a week is done once.
        try squat(week: 4, on: "2026-07-27", 300)
        try threeWeeks()
        let page = try page(detail(try squat()))

        #expect(page.months.map(\.title) == ["August 2026", "July 2026"])
        #expect(page.months.map { $0.sessions.count } == [3, 1])
    }

    /// A chip tapped shows its latest page.
    @Test func aChipShowsItsLatestPage() throws {
        try threeWeeks()
        let model = detail(try squat())

        model.pick(.all)

        #expect(model.chip == .all)
        #expect(try page(model).label == "Aug 3 – Aug 20")
        #expect(try page(model).canGoBack == false)
    }

    /// An exercise the program the app is on does not hold as a main lift is an accessory (rule 3).
    @Test func anAccessoryOfTheProgramIsNotAMainLift() throws {
        let program = try Program.sample("pillars")
        let mains = Set(program.mainLifts.map(\.lift.id))
        let accessory = try #require(
            program.sessions.flatMap(\.exercises).map(\.exercise).first { !mains.contains($0.id) && $0.takesWeight })

        let shown = try page(detail(accessory))
        #expect(shown.isMainLift == false)
        #expect(shown.trend == nil)
        #expect(shown.weight != nil)
    }

    /// Progress's lift tile pushes its Exercise detail on the tab (rule 6).
    @Test func aLiftTileOpensItsExerciseDetail() throws {
        try threeWeeks()
        let progress = home().programs.progress()
        progress.appear()
        guard case .loaded(let page)? = progress.page else { throw NoPage(page: String(describing: progress.page)) }
        let squat = try squat()
        let tile = try #require(page.lifts.first { $0.id == squat.id })

        progress.open(tile)

        guard case .exercise(let detail, nil) = progress.path.last else {
            Issue.record("Nothing was pushed")
            return
        }
        #expect(detail.title == "Back Squat")
    }

    /// A row opens its workout's Session detail.
    @Test func aRowOpensItsSession() throws {
        try threeWeeks()
        let model = detail(try squat())
        var opened: (UUID, Exercise.ID)?
        model.openSession = { opened = ($0, $1) }
        let row = try #require(try page(model).sessions.first)

        model.open(row)

        #expect(opened?.0 == row.workoutID)
        // At the exercise: "already scrolled to the exercise" (APEX README, Exercise detail).
        #expect(opened?.1 == "back-squat")
    }

    /// A rep record opens the workout that set it, at the exercise, as a Sessions row does.
    @Test func aRepRecordOpensItsSessionAtTheExercise() throws {
        try threeWeeks()
        let model = detail(try squat())
        var opened: (UUID, Exercise.ID)?
        model.openSession = { opened = ($0, $1) }
        let record = try #require(try page(model).records.standing.first)

        model.open(record)

        #expect(opened?.0 == record.workoutID)
        #expect(opened?.1 == "back-squat")
    }

    /// The bell marks it stale; shown again, it reads again.
    @Test func itReadsAgainWhenShownAfterAWrite() throws {
        try squat(week: 1, on: "2026-08-03", 300)
        let model = detail(try squat())
        try squat(week: 2, on: "2026-08-10", 310)

        model.appear()
        #expect(try page(model).sessions.count == 1)

        model.storageChanged()
        model.appear()
        #expect(try page(model).sessions.count == 2)
    }

    /// ‹ goes to the page before and › back; neither moves past its end.
    @Test func theArrowsMovePagesAndStopAtTheEnds() throws {
        // A session in December 2025 gives 6M a second page.
        try squat(week: 4, on: "2025-12-01", 300)
        try threeWeeks()
        let model = detail(try squat())
        let latest = try page(model).label

        model.forward()
        #expect(try page(model).label == latest)
        // An arrow with nowhere to go turns nothing: the label slides in only on a turn, as Progress's (motion 23a).
        #expect(model.turns == PeriodTurns())

        model.back()
        let earlier = try page(model)
        #expect(earlier.label != latest)
        #expect(earlier.canGoBack == false)
        #expect(earlier.canGoForward)
        #expect(model.turns == PeriodTurns(count: 1, lastWentBack: true))

        model.back()
        #expect(try page(model).label == earlier.label)
        #expect(model.turns.count == 1)

        model.forward()
        #expect(try page(model).label == latest)
        #expect(try page(model).canGoForward == false)
        #expect(model.turns == PeriodTurns(count: 2, lastWentBack: false))
    }

    /// With no program on, an exercise is a main lift when any built-in program has it as one (rule 3).
    @Test func withNoProgramOnAnyProgramsMainLiftIsOne() throws {
        try fixture.store.endRun(on: day("2026-08-20"))

        #expect(try page(detail(try squat())).isMainLift)
        #expect(
            try page(detail(Exercise(id: "hammer-curl", name: "Hammer Curl", takesWeight: true))).isMainLift == false)
    }

    /// The program the app is on does not hold it: a main lift when any built-in program has it as one (rule 3).
    @Test func anExerciseOutsideTheProgramFallsBackToEveryProgram() throws {
        #expect(try page(detail(Exercise(id: "deadlift", name: "Deadlift"))).isMainLift)
    }

    /// No session on the page: Now is the app's no-value mark, as Progress's tile.
    @Test func nowWithNoSessionIsTheNoValueMark() throws {
        #expect(try page(detail(try squat())).now == "–")
    }

    /// Best reaches back before the period: all time to its last day (rule 4).
    @Test func bestIsFromBeforeThePeriodToo() throws {
        // 400 × 5: 466.7.
        try squat(week: 4, on: "2025-12-01", 400)
        try threeWeeks()
        let page = try page(detail(try squat()))

        #expect(page.now == "362")
        #expect(page.best == "467 · Dec 1")
    }

    /// Two sessions with the same est. 1RM: Best is the day it was first lifted.
    @Test func bestOnATieIsTheEarliestDay() throws {
        try squat(week: 1, on: "2026-08-03", 300)
        try squat(week: 2, on: "2026-08-10", 300)

        #expect(try page(detail(try squat())).best == "350 · Aug 3")
    }

    /// The change against the sessions before the page (Progress's rule): a gain in moss, a drop in grey.
    @Test func theChangeIsAgainstTheBaseline() throws {
        // Before the page: 300 × 5, 350; on it, 361.7.
        try squat(week: 4, on: "2025-12-01", 300)
        try threeWeeks()
        #expect(try page(detail(try squat())).change == PercentChange(text: "+3%", isGain: true))
    }

    @Test func aDropIsGrey() throws {
        // Before the page: 420 × 5, 490; on it, 361.7.
        try squat(week: 4, on: "2025-12-01", 420)
        try threeWeeks()
        #expect(try page(detail(try squat())).change == PercentChange(text: "−26%", isGain: false))
    }

    /// A session's est. 1RM has one home: a row says what Progress's tile and Now say, a set of no reps scored by
    /// neither.
    @Test func aRowAndNowAgreeOnASetOfNoReps() throws {
        fixture.clock.now = try #require(ISO8601DateFormatter().date(from: "2026-08-03T12:00:00Z"))
        try done(week: 1, session: "lower-strength-squat", sets: ["back-squat": [1: lift(400, 0), 2: lift(300, 5)]])
        let page = try page(detail(try squat()))
        let tile = try #require(try self.page(model()).lifts.first { $0.id == "back-squat" })

        #expect(page.sessions.first?.number(isMainLift: true) == "350")
        #expect(page.now == "350")
        #expect(tile.value == "350")
    }

    /// The Progress tab as the app wires it, shown.
    private func progressTab() -> ProgressModel {
        let progress = AppModel(home: home()).progress
        progress.appear()
        return progress
    }

    /// The tab's path: what Progress pushed, newest last.
    private func pushed(_ progress: ProgressModel) throws -> ExerciseDetailModel {
        guard case .loaded(let page)? = progress.page else { throw NoPage(page: String(describing: progress.page)) }
        progress.open(try #require(page.lifts.first { $0.id == "back-squat" }))
        guard case .exercise(let detail, nil) = progress.path.last else { throw NoPage(page: "\(progress.path)") }
        return detail
    }

    /// On Progress, a row pushes its Session detail and Show all its pages, on Progress's path.
    @Test func onProgressARowAndShowAllPushOnItsPath() throws {
        try threeWeeks()
        let progress = progressTab()
        let detail = try pushed(progress)

        detail.open(try #require(try page(detail).sessions.first))
        guard case .sessionDetail = progress.path.last else {
            Issue.record("No Session detail was pushed")
            return
        }
        detail.showAllRecords()
        guard case .exercise(let records, .records) = progress.path.last else {
            Issue.record("Rep records was not pushed")
            return
        }
        #expect(records === detail)
        detail.showAllSessions()
        guard case .exercise(let sessions, .sessions) = progress.path.last else {
            Issue.record("Sessions was not pushed")
            return
        }
        #expect(sessions === detail)
    }

    /// The bell reaches a pushed Exercise detail through Progress: shown again, it reads again.
    @Test func progressMarksItsPushedDetailStale() throws {
        try squat(week: 1, on: "2026-08-03", 300)
        let progress = progressTab()
        let detail = try pushed(progress)
        try squat(week: 2, on: "2026-08-10", 310)

        progress.storageChanged()
        detail.appear()

        #expect(try page(detail).sessions.count == 2)
    }

    @Test func aReadThatFailsIsShownAsAFailure() throws {
        let storage = FailingStorage(fixture.store)
        storage.failsHistoryRead = true

        guard case .failed = detail(try squat(), storage).page else {
            Issue.record("A failed read was passed off as a page")
            return
        }
    }
}
