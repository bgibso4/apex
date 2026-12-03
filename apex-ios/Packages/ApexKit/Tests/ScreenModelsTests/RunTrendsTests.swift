import Core
import Foundation
import ScreenModels
import Store
import TestSupport
import Testing
import Training

/// Trends (plan 2026-12-03-run-tab, PR 3; the demo's Trends; run-decisions 7b, 8a, 26a, 27c), from the demo's
/// twelve runs seen on Thursday 2026-08-20: eleven weeks, the first Jun 5 to Jun 11, the last Aug 14 to Aug 20.
@MainActor struct RunTrendsTests {
    private let store: Store
    private let today: Day

    init() throws {
        store = try Store(.inMemory)
        today = try #require(Day(iso: "2026-08-20"))
        for run in LoggedRun.samples(endingOn: today) { try store.saveRun(run) }
    }

    private func trends() throws -> RunTrendsModel {
        let model = ProgramsModel(
            programs: Program.samples,
            storage: store,
            today: { [today] in today },
            now: { .now },
            zone: { .gmt }
        )
        .runLog()
        model.appear()
        model.openTrends()
        guard case .trends(let trends)? = model.path.last else {
            Issue.record("No Trends: \(model.path)")
            throw CancellationError()
        }
        return trends
    }

    private func page(_ trends: RunTrendsModel) throws -> RunTrendsPage {
        guard case .loaded(let page) = trends.page else {
            Issue.record("No page: \(trends.page)")
            throw CancellationError()
        }
        return page
    }

    private func values(_ page: RunTrendsPage) -> [String] { page.graphs.map(\.value) }

    @Test func sixMonthsOpensOnTheWeeksSinceTheFirstRunWithTheirAverages() throws {
        let trends = try trends()
        let page = try page(trends)

        #expect(trends.chip == .sixMonths)
        // The week that holds the first run, Jun 6, begins on Jun 5.
        #expect(page.label == "Jun 5 – Aug 20")
        #expect(page.weeks == 11)
        #expect(!page.canGoBack && !page.canGoForward)
        #expect(page.caption == "Averages")
        #expect(page.graphs.map(\.title) == ["Distance / week", "Runs / week", "Pace", "Pain during", "Pain after"])
        let units: [String?] = ["mi", nil, "/mi", nil, nil]
        #expect(page.graphs.map(\.unit) == units)
        // 41.8 mi and 12 runs over 11 weeks, a week with none counting 0.
        #expect(Array(values(page)[0...1]) == ["3.8", "1.1"])
        #expect(page.graphs.allSatisfy { $0.chart.levels.count == 11 || $0.chart.marks == .none })
    }

    @Test func aPickedWeekIsEveryGraphsNumberAndTheCaption() throws {
        let trends = try trends()
        trends.pick(week: 10)
        let page = try page(trends)

        #expect(page.caption == "Week of Aug 14")
        #expect(page.isPicked)
        // Aug 15's 5.2 mi and Aug 18's 3.4; pains 3 and 2, after 3 and 3.
        #expect(Array(values(page)[0...1]) == ["8.6", "2"])
        #expect(Array(values(page)[3...4]) == ["2.5", "3"])
        #expect(page.graphs.allSatisfy { $0.chart.picked == 10 })

        trends.release()
        #expect(try self.page(trends).caption == "Averages")
        #expect(try self.page(trends).graphs.allSatisfy { $0.chart.picked == nil })
    }

    @Test func aPickedWeekWithNoRunSaysNoneAndADash() throws {
        let trends = try trends()
        trends.pick(week: 2)
        let page = try page(trends)

        #expect(page.caption == "Week of Jun 19")
        #expect(values(page) == ["0.0", "0", "–", "–", "–"])
    }

    @Test func aWeekPastTheGraphShowsTheAverages() throws {
        let trends = try trends()
        trends.pick(week: 11)

        #expect(try page(trends).caption == "Averages")
    }

    @Test func aFingerAlongTheGraphIsTheWeekUnderItKeptToTheWeeksShown() throws {
        let page = try page(try trends())

        // Eleven weeks: each an eleventh of the width.
        #expect(page.week(at: 0) == 0)
        #expect(page.week(at: 0.5 / 11) == 0)
        #expect(page.week(at: 1 / 11 + 0.001) == 1)
        #expect(page.week(at: 0.999) == 10)
        #expect(page.week(at: 1) == 10)
        #expect(page.week(at: -0.2) == 0)
        #expect(page.week(at: 1.4) == 10)
    }

    @Test func distancePaceAndPainDuringHaveAKeyTheOthersNone() throws {
        let graphs = try page(try trends()).graphs

        #expect(graphs.map(\.legend) == ["each week", nil, "each week", "each run", nil])
    }

    @Test func eachScaleHasItsTicksAndTheMonthsAreUnderTheGraphs() throws {
        let graphs = try page(try trends()).graphs

        // The most in a week is 8.6 mi: a scale to 9. Two runs at most: at least 2. Pains up to 4: at least 6.
        #expect(graphs[0].chart.ticks.map(\.text) == ["0", "4.5", "9"])
        #expect(graphs[1].chart.ticks.map(\.text) == ["0", "1", "2"])
        #expect(graphs[3].chart.ticks.map(\.text) == ["0", "3", "6"])
        let halves: [Double] = [0, 0.5, 1]
        #expect(graphs[0].chart.ticks.map(\.level) == halves)
        // Pace: the slowest at the foot, the fastest at the top, whole minutes reaching 10:00.
        #expect(graphs[2].chart.ticks.map(\.level) == halves)
        // Every week between 9:10 and 9:55 a mile: 9:00 to 11:00, two minutes at least.
        #expect(graphs[2].chart.ticks.map(\.text) == ["11:00", "10:00", "9:00"])
        #expect(graphs[0].chart.months.map(\.text) == ["Jun", "Jul", "Aug"])
        let along: [Double] = [0.5 / 11, 3.5 / 11, 8.5 / 11]
        #expect(graphs[0].chart.months.map(\.along) == along)
    }

    @Test func aMonthLabelCloserThanThreeWeeksToTheNextIsLeftOut() throws {
        // Five weeks ending Aug 6 to Sep 3: September begins at the fifth, four weeks after August.
        let apart = RunTrendsPage.months(last: try #require(Day(iso: "2026-09-03")), weeks: 5)
        #expect(apart.map(\.text) == ["Aug", "Sep"])

        // Ending Aug 20 to Sep 17: September begins at the third, two weeks after: August is left out.
        let close = RunTrendsPage.months(last: try #require(Day(iso: "2026-09-17")), weeks: 5)
        #expect(close.map(\.text) == ["Sep"])
    }

    @Test func theArrowsStepBackToAnEarlierPageAndForwardAgain() throws {
        try store.saveRun(LoggedRun(day: today.adding(days: -300), meters: 5_000, seconds: 1_500))
        let trends = try trends()
        #expect(try page(trends).weeks == 26)
        #expect(try page(trends).label == "Feb 20 – Aug 20")
        #expect(try page(trends).canGoBack)

        trends.pick(week: 3)
        trends.back()
        let earlier = try page(trends)
        #expect(earlier.label == "Oct ’25 – Feb ’26")
        // Oct 24 to Feb 19: the page after it begins on Feb 20.
        #expect(earlier.weeks == 17)
        #expect(!earlier.canGoBack && earlier.canGoForward)
        #expect(trends.picked == nil)
        #expect(trends.turns.count == 1 && trends.turns.lastWentBack)

        trends.pick(week: 0)
        #expect(try page(trends).caption == "Week of Oct 24, 2025")

        trends.forward()
        #expect(try page(trends).label == "Feb 20 – Aug 20")
    }

    @Test func everyWeekIsOnOnePageOfSixMonthsAndOfAYear() throws {
        // A run 400 days back: 58 weeks hold a day since it.
        try store.saveRun(LoggedRun(day: today.adding(days: -400), meters: 5_000, seconds: 1_500))
        let trends = try trends()
        var weeks: [Int] = []
        for chip in [ProgressChip.sixMonths, .year] {
            trends.pick(chip)
            var counted = try page(trends).weeks
            while try page(trends).canGoBack {
                trends.back()
                counted += try page(trends).weeks
            }
            weeks.append(counted)
        }

        #expect(weeks == [58, 58])
        // Back to 1Y's latest page.
        trends.pick(.all)
        trends.pick(.year)
        #expect(try page(trends).weeks == 52)
        #expect(try page(trends).label == "Aug ’25 – Aug ’26")
    }

    @Test func aChipOpensOnItsLatestPage() throws {
        try store.saveRun(LoggedRun(day: today.adding(days: -300), meters: 5_000, seconds: 1_500))
        let trends = try trends()
        trends.back()
        trends.pick(.all)

        let page = try page(trends)
        #expect(page.label == "Oct ’25 – Aug ’26")
        #expect(page.weeks == 43)

        trends.pick(.program)
        #expect(try self.page(trends).label == "No program")
    }

    @Test func aProgramThatBeginsInThreeWeeksIsTheWeekEndingToday() throws {
        try store.startRun(of: "pillars", on: today.adding(days: 21))
        let trends = try trends()
        trends.pick(.program)

        #expect(try page(trends).weeks == 1)
        #expect(try page(trends).graphs.allSatisfy { $0.chart.months.count == 1 })
    }

    @Test func inKilometersDistanceAndPaceAreInKilometers() throws {
        try store.setDistanceUnit(.kilometers)
        let page = try page(try trends())

        let units: [String?] = ["km", nil, "/km"]
        #expect(Array(page.graphs.map(\.unit)[0...2]) == units)
    }
}
