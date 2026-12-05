import Core
import Foundation
import ScreenModels
import Store
import TestSupport
import Testing
import Training

/// Runs, behind the Run tab's Show all (run-decisions 9a; plan 2026-12-03-run-tab, PR 3), and what the tab pushes,
/// from the demo's twelve runs seen on Thursday 2026-08-20.
@MainActor struct RunsTests {
    private let store: Store
    private let today: Day

    init() throws {
        store = try Store(.inMemory)
        today = try #require(Day(iso: "2026-08-20"))
    }

    private func model(_ storage: (any AppStorage)? = nil) -> RunModel {
        let model = ProgramsModel(
            programs: Program.samples,
            storage: storage ?? store,
            today: { [today] in today },
            now: { .now },
            zone: { .gmt }
        )
        .runLog()
        model.appear()
        return model
    }

    private func samples() throws {
        for run in LoggedRun.samples(endingOn: today) { try store.saveRun(run) }
    }

    private func months(_ model: RunModel) throws -> [RunMonth] {
        guard case .loaded(let page)? = model.page else {
            Issue.record("No page: \(String(describing: model.page))")
            throw CancellationError()
        }
        return page.months
    }

    @Test func runsAreByMonthNewestFirstWithTheirCountAndDistance() throws {
        try samples()
        let months = try months(model())

        #expect(months.map(\.name) == ["August", "July", "June"])
        #expect(months.map(\.note) == ["4 runs · 16.0 mi", "5 runs · 16.5 mi", "3 runs · 9.3 mi"])
        #expect(months[0].rows.map(\.dayOfMonth) == ["18", "15", "7", "1"])
        #expect(months.flatMap(\.rows).count == 12)
    }

    @Test func aMonthOfAnotherYearSaysItsYearAndOneRunIsARun() throws {
        try store.saveRun(LoggedRun(day: try #require(Day(iso: "2025-12-30")), meters: 5_000, seconds: 1_500))
        try store.saveRun(LoggedRun(day: try #require(Day(iso: "2026-01-02")), meters: 5_000, seconds: 1_500))
        let months = try months(model())

        #expect(months.map(\.name) == ["January", "December 2025"])
        #expect(months.map(\.note) == ["1 run · 3.1 mi", "1 run · 3.1 mi"])
    }

    @Test func aMonthsDistanceFollowsTheDistanceSetting() throws {
        try samples()
        try store.setDistanceUnit(.kilometers)

        #expect(try months(model()).first?.note == "4 runs · 25.7 km")
    }

    @Test func aRunDeletedFromRunsLeavesItsMonth() throws {
        try samples()
        let model = model()
        model.showAll()
        model.open(try #require(try months(model).first?.rows.first?.id))
        model.delete()

        #expect(try months(model).first?.note == "3 runs · 12.6 mi")
        #expect(model.path == [.runs])
    }

    @Test func showAllPushesRunsAndATileTrends() throws {
        try samples()
        let model = model()
        model.showAll()
        #expect(model.path == [.runs])

        model.path = []
        model.openTrends()
        guard case .trends(let trends)? = model.path.first, case .loaded = trends.page else {
            Issue.record("Expected Trends, got \(model.path)")
            return
        }
    }

    @Test func aFailedReadOfTheProgramsIsTrendsFailureAndNeverAnEmptyPage() throws {
        try samples()
        let storage = FailingStorage(store)
        storage.failsHistoryRead = true
        let model = model(storage)
        model.openTrends()

        guard case .trends(let trends)? = model.path.first, case .failed = trends.page else {
            Issue.record("Expected a failure, got \(model.path)")
            return
        }
    }
}
