import Core
import Foundation
import ScreenModels
import Store
import TestSupport
import Testing
import Training

/// The Run tab's page (design/export/app/run.dc.html; run-decisions; plan 2026-12-03-run-tab), from the demo's
/// twelve runs (`LoggedRun.samples`) seen on Thursday 2026-08-20, as the demo is, unless a test says otherwise.
@MainActor struct RunModelTests {
    private let store: Store
    private let today: Day

    init() throws {
        store = try Store(.inMemory)
        today = try #require(Day(iso: "2026-08-20"))
    }

    private func model(_ storage: (any AppStorage)? = nil) -> RunModel {
        ProgramsModel(
            programs: Program.samples,
            storage: storage ?? store,
            today: { [today] in today },
            now: { .now },
            zone: { .gmt }
        )
        .runLog()
    }

    private func samples() throws {
        for run in LoggedRun.samples(endingOn: today) { try store.saveRun(run) }
    }

    private func page(_ model: RunModel) throws -> RunPage {
        model.appear()
        guard case .loaded(let page)? = model.page else {
            Issue.record("No page: \(String(describing: model.page))")
            throw CancellationError()
        }
        return page
    }

    // MARK: - Reading

    @Test func theTabReadsOnlyOnceShown() {
        #expect(model().page == nil)
    }

    @Test func aFailedReadIsShownAndNeverAnEmptyTab() throws {
        let model = model(FailingStorage(store, failsReads: true))
        model.appear()

        guard case .failed? = model.page else {
            Issue.record("Expected a failure, got \(String(describing: model.page))")
            return
        }
    }

    @Test func withNoRunTheTabHasNoLastRunRowsOrTrends() throws {
        let page = try page(model())

        #expect(page.lastRun == nil)
        #expect(page.recent.isEmpty)
        #expect(page.tiles.isEmpty)
    }

    @Test func aRunKeptSinceIsReadWhenTheTabIsNextShown() throws {
        let model = model()
        model.appear()
        try samples()
        model.appear()
        #expect(try page(model).lastRun == nil)

        model.storageChanged()
        #expect(try page(model).lastRun?.distance == "3.4")
    }

    // MARK: - Last run

    @Test func lastRunIsTheNewestWithItsNumbers() throws {
        try samples()
        let last = try #require(try page(model()).lastRun)

        #expect(last.date == "Tue, Aug 18")
        #expect(last.distance == "3.4")
        #expect(last.unit == "mi")
        #expect(last.line == "Treadmill · 2 days ago")
        #expect(last.time == "32:00")
        #expect(last.pace == "9:25 /mi")
        #expect(last.pain == "2")
        #expect(last.after == "3")
    }

    @Test func lastRunSaysTodayAndYesterdayByCalendarDay() throws {
        try store.saveRun(LoggedRun(day: today, meters: 5_000, seconds: 1_500, place: .outside, hasIntervals: true))
        #expect(try page(model()).lastRun?.line == "Outside · Intervals · Today")

        let yesterday = try store.loggedRuns()[0]
        var moved = yesterday
        moved.day = today.adding(days: -1)
        try store.saveRun(moved)
        let model = model()
        #expect(try page(model).lastRun?.line == "Outside · Intervals · Yesterday")
    }

    @Test func aPainNotGivenIsADashAndAfterIsLeftOut() throws {
        try store.saveRun(LoggedRun(day: today, meters: 5_000, seconds: 1_500))
        let last = try #require(try page(model()).lastRun)

        #expect(last.pain == "–")
        #expect(last.after == nil)
    }

    @Test func theBarsAreTheLastEightOldestFirstToTheLongest() throws {
        try samples()
        let bars = try #require(try page(model()).lastRun?.bars)

        #expect(bars.count == 8)
        #expect(bars.map(\.isNewest) == Array(repeating: false, count: 7) + [true])
        // The longest of the eight is 5.2 mi, the second newest.
        #expect(bars[6].height == 1)
        #expect(abs(bars[7].height - 3.4 / 5.2) < 0.000_1)
    }

    @Test func aTinyRunKeepsAStubOfABar() throws {
        try store.saveRun(LoggedRun(day: today.adding(days: -1), meters: 10_000, seconds: 3_000))
        try store.saveRun(LoggedRun(day: today, meters: 1, seconds: 10))
        let bars = try #require(try page(model()).lastRun?.bars)

        #expect(bars.last?.height == 3.0 / 44)
    }

    // MARK: - Recent runs

    @Test func recentRunsAreTheFourNewestThenShowAll() throws {
        try samples()
        let page = try page(model())

        #expect(page.recent.map(\.dayOfMonth) == ["18", "15", "7", "1"])
        #expect(page.recent[3].weekday == "Sat")
        #expect(page.recent[3].title == "Treadmill · Intervals · 3.8 mi")
        #expect(page.recent[3].detail == "36:45 · 9:40 /mi · Pain 2 · After 2")
        #expect(page.showAll == "Show all 12")
    }

    @Test func aRowLeavesOutThePainsNotGiven() throws {
        try store.saveRun(LoggedRun(day: today, meters: 1_609.344, seconds: 3_725))

        // An hour and more is written with its hours; a pace is minutes a mile (`Measures`).
        #expect(try page(model()).recent.first?.detail == "1:02:05 · 62:05 /mi")
    }

    @Test func distanceAndPaceFollowTheDistanceSetting() throws {
        try samples()
        try store.setDistanceUnit(.kilometers)
        let page = try page(model())

        #expect(page.lastRun?.distance == "5.5")
        #expect(page.lastRun?.unit == "km")
        #expect(page.lastRun?.pace == "5:51 /km")
        #expect(page.recent.first?.title == "Treadmill · 5.5 km")
        #expect(page.tiles.first?.unit == "km avg")
    }

    // MARK: - Trends

    @Test func theTilesAverageTheTwelveWeeksEndingToday() throws {
        try samples()
        let tiles = try page(model()).tiles

        #expect(tiles.map(\.title) == ["Distance / week", "Runs / week", "Pace", "Pain"])
        // Twelve weeks of 7 days ending today: 41.8 mi, a week with no run counting 0.
        #expect(tiles.map(\.value) == ["3.5", "1.0", "9:43", "2.4 · 2.8"])
        #expect(tiles.map(\.unit) == ["mi avg", "avg", "/mi avg", "avg"])
        #expect(tiles.map(\.foot) == [.line("This week 8.6"), .line("This week 2"), .line("Last run 9:25"), .legend])
    }

    @Test func aWeekWithNoRunHasNoMarkAndTheLineCarriesOn() throws {
        try samples()
        let distance = try page(model()).tiles[0].chart

        #expect(distance.marks == .bars)
        #expect(distance.levels.count == 12)
        // The oldest shown week, 78 to 84 days back, and the fourth have no run.
        #expect(distance.levels[0] == nil)
        #expect(distance.levels[3] == nil)
        // This week's 8.6 mi on a scale to 9.
        #expect(abs((distance.levels[11] ?? 0) - 8.6 / 9) < 0.000_1)
        #expect(distance.lines.count == 1)
        #expect(distance.lines[0].count == 12)
    }

    @Test func paceIsDotsWithFasterHigherAndPainIsTwoLines() throws {
        try samples()
        let tiles = try page(model()).tiles

        #expect(tiles[2].chart.marks == .dots)
        let pain = tiles[3].chart
        #expect(pain.marks == .none)
        #expect(pain.levels.isEmpty)
        #expect(pain.lines.count == 2)
    }

    @Test func aFasterWeekIsHigherOnAScaleOfWholeMinutesThatReachesTenMinutes() throws {
        // 5 km in 25:00 is 8:03 a mile; in 33:20, 10:44.
        try store.saveRun(LoggedRun(day: today.adding(days: -7), meters: 5_000, seconds: 2_000))
        try store.saveRun(LoggedRun(day: today, meters: 5_000, seconds: 1_500))
        let levels = try page(model()).tiles[2].chart.levels
        let mile = 1_609.344

        // The scale runs from 8:00 at the top to 11:00 at the foot.
        #expect(abs((levels[11] ?? 0) - (660 - 1_500 * mile / 5_000) / 180) < 0.000_1)
        #expect(abs((levels[10] ?? 0) - (660 - 2_000 * mile / 5_000) / 180) < 0.000_1)
        #expect((levels[11] ?? 0) > (levels[10] ?? 0))
        #expect(levels.compactMap(\.self).count == 2)
    }

    @Test func aFastRunnersPaceScaleStillReachesTenMinutes() throws {
        try store.saveRun(LoggedRun(day: today, meters: 5_000, seconds: 1_500))
        let level = try #require(try page(model()).tiles[2].chart.levels[11])

        // From 8:00 to 10:00, two minutes at least.
        #expect(abs(level - (600 - 1_500 * 1_609.344 / 5_000) / 120) < 0.000_1)
    }

    @Test func oneRunAWeekIsHalfwayUpRunsScaleOfAtLeastTwo() throws {
        try store.saveRun(LoggedRun(day: today, meters: 5_000, seconds: 1_500))

        #expect(try page(model()).tiles[1].chart.levels[11] == 0.5)
    }

    @Test func painsScaleIsEvenAndAtLeastSix() throws {
        try store.saveRun(LoggedRun(day: today, meters: 5_000, seconds: 1_500, painDuring: 3, painAfter: 9))
        let lines = try page(model()).tiles[3].chart.lines

        #expect(lines[0].last == 0.3)
        #expect(lines[1].last == 0.9)
    }

    @Test func aPainLineCarriesItsLastLevelOverWeeksWithNoneAndStartsAtItsFirst() throws {
        // Pain 4 eight weeks back (the fourth shown week), then none until 2 today, on a scale to 6.
        try store.saveRun(LoggedRun(day: today.adding(days: -56), meters: 5_000, seconds: 1_500, painDuring: 4))
        try store.saveRun(LoggedRun(day: today, meters: 5_000, seconds: 1_500, painDuring: 2))
        let during = try page(model()).tiles[3].chart.lines[0]

        #expect(during == Array(repeating: 4.0 / 6, count: 11) + [2.0 / 6])
    }

    @Test func theDistanceLineIsTheFourWeekAverageCountingEmptyWeeks() throws {
        // 9 mi this week and none in the three before: 2.25 a week on a scale to 9.
        try store.saveRun(LoggedRun(day: today, meters: Measures.meters(9, in: .miles), seconds: 5_000))
        let line = try page(model()).tiles[0].chart.lines[0]

        #expect(abs((line.last ?? 0) - 0.25) < 0.000_1)
        #expect(line.dropLast().allSatisfy { $0 == 0 })
    }

    @Test func aRunDatedAfterTodayIsInNoWeek() throws {
        try store.saveRun(LoggedRun(day: today.adding(days: 1), meters: 5_000, seconds: 1_500))
        try store.saveRun(LoggedRun(day: today, meters: 5_000, seconds: 1_500))
        let tiles = try page(model()).tiles

        #expect(tiles[0].foot == .line("This week 3.1"))
        #expect(tiles[1].foot == .line("This week 1"))
    }

    @Test func withNoPainGivenThePainTileIsADash() throws {
        try store.saveRun(LoggedRun(day: today, meters: 5_000, seconds: 1_500))

        #expect(try page(model()).tiles[3].value == "–")
    }

    @Test func aRunBeforeTheTwelveWeeksIsInNoMarkButStillInTheTileAverageLine() throws {
        try store.saveRun(LoggedRun(day: today.adding(days: -84), meters: 5_000, seconds: 1_500))
        try store.saveRun(LoggedRun(day: today, meters: 5_000, seconds: 1_500))
        let distance = try page(model()).tiles[0]

        #expect(distance.chart.levels.compactMap(\.self).count == 1)
        // The 4-week line over the first shown week already counts the week before it.
        #expect((distance.chart.lines.first?.first ?? 0) > 0)
    }
}
