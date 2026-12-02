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

    /// The title is the name, and the line under it the body parts it trains.
    @Test func itIsTitledTheExercise() throws {
        let model = detail(try squat())

        #expect(model.title == "Back Squat")
        #expect(model.subheader == "Legs")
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

        #expect(try page(detail(accessory)).isMainLift == false)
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
        var opened: UUID?
        model.openSession = { opened = $0 }
        let row = try #require(try page(model).sessions.first)

        model.open(row)

        #expect(opened == row.workoutID)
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

    @Test func aReadThatFailsIsShownAsAFailure() throws {
        let storage = FailingStorage(fixture.store)
        storage.failsHistoryRead = true

        guard case .failed = detail(try squat(), storage).page else {
            Issue.record("A failed read was passed off as a page")
            return
        }
    }
}
