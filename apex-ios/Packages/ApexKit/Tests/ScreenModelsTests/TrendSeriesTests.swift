import Core
import Foundation
import ScreenModels
import TestSupport
import Testing
import Training

/// Exercise detail's est. 1RM graph, as values (plan 2026-12-02-exercise-detail, PR 2; exercise-detail-notes,
/// "Main-lift graph" and "Program blocks on the graph").
struct TrendSeriesTests {
    private let start = day("2026-10-01")
    private let end = day("2026-10-31")

    /// A session on `date` of one set whose est. 1RM is `estimatedMax`: 30 reps double the weight (Epley).
    private func session(_ date: String, _ estimatedMax: Double) -> ExerciseSession {
        ExerciseSession(
            workoutID: UUID(),
            day: day(date),
            sets: [SetValues(pounds: estimatedMax / 2, reps: 30)],
            rpe: 8,
            program: "Pillars",
            isDeload: false,
            hasRecord: false,
            measures: .standard)
    }

    /// `sessions` the oldest first, given the newest first as the page holds them.
    private func series(_ sessions: [ExerciseSession], runs: [ProgressRun] = []) -> TrendSeries {
        TrendSeries(of: sessions.reversed(), runs: runs, over: start...end, measures: .standard)
    }

    @Test func sessionsArePlacedAlongThePeriodAndThoseOutsideItAreLeftOut() {
        let trend = series([
            session("2026-09-20", 300), session("2026-10-01", 310), session("2026-10-16", 320),
            session("2026-10-31", 315), session("2026-11-02", 400),
        ])

        #expect(trend.sessions.map(\.along) == [0, 0.5, 1])
        #expect(trend.sessions.map(\.estimatedMax) == [310, 320, 315])
    }

    /// The best so far counts what came before the period; a PR is a session that raised it.
    @Test func theBestSoFarStartsFromBeforeThePeriodAndEachRiseIsARecord() {
        let trend = series([
            session("2026-09-20", 315), session("2026-10-01", 310), session("2026-10-16", 320),
            session("2026-10-31", 330),
        ])

        #expect(trend.bestBefore == 315)
        #expect(trend.sessions.map(\.best) == [315, 320, 330])
        #expect(trend.sessions.map(\.isRecord) == [false, true, true])
        #expect(trend.hasRecord)
        #expect(
            trend.steps == [.init(along: 0, pounds: 315), .init(along: 0.5, pounds: 320), .init(along: 1, pounds: 330)])
    }

    /// A range with no PR draws the best before it across the graph, dashed.
    @Test func aRangeWithNoRecordHoldsTheBestBeforeIt() {
        let trend = series([session("2026-09-20", 370), session("2026-10-16", 340)])

        #expect(!trend.hasRecord)
        #expect(trend.steps == [.init(along: 0, pounds: 370), .init(along: 1, pounds: 370)])
    }

    /// With nothing before, the first session is where the best begins, not a PR.
    @Test func theFirstSessionEverStartsTheBestWithoutARecord() {
        let trend = series([session("2026-10-16", 300), session("2026-10-31", 310)])

        #expect(trend.sessions.map(\.isRecord) == [false, true])
        #expect(trend.steps.first == .init(along: 0.5, pounds: 300))
    }

    /// The line is `TrendLine`'s: joined as they are under eight sessions, each with its dot (the demo's Program
    /// chip; NEEDS BEN), a median of three from eight.
    @Test func theLineIsSmoothedAsTheTilesLine() {
        let few = series([session("2026-10-01", 300), session("2026-10-02", 400), session("2026-10-03", 300)])
        let days = (1...8).map { String(format: "2026-10-%02d", $0) }
        let many = series(zip(days, [300, 400, 300, 300, 300, 300, 300, 300]).map { session($0, $1) })

        #expect(few.sessions.map(\.line) == [300, 400, 300])
        #expect(many.sessions[1].line == 300)
        #expect(few.marksSessions)
        #expect(!many.marksSessions)
    }

    /// Three lines at round values, the smallest even step that leaves the most under the top.
    @Test func theScaleIsThreeRoundLinesCoveringTheLineAndTheBest() {
        let program = series([session("2026-09-01", 370), session("2026-10-01", 339), session("2026-10-31", 348)])
        let months = series([session("2026-09-01", 304), session("2026-10-01", 370)])

        #expect(program.scale == [330, 355, 380])
        #expect(months.scale == [300, 340, 380])
        #expect(program.level(380) == 1)
        #expect(program.level(355) == 0.5)
    }

    /// A month's label sits at its first day; with fewer than two, the period's ends are labelled.
    @Test func monthsAreLabelledAtTheirFirstDay() {
        let half = TrendSeries(of: [], runs: [], over: day("2026-05-14")...day("2026-11-10"), measures: .standard)
        let short = TrendSeries(of: [], runs: [], over: day("2026-10-29")...day("2026-11-10"), measures: .standard)

        #expect(half.months.map(\.text) == ["Jun", "Jul", "Aug", "Sep", "Oct", "Nov"])
        #expect(half.months.allSatisfy { $0.anchor == .center })
        #expect(short.months.map(\.text) == ["Oct 29", "Nov 10"])
        #expect(short.months.map(\.anchor) == [.leading, .trailing])
        #expect(short.months.map(\.along) == [0, 1])
    }

    /// Past fourteen months, the quarters, January with its year (the demo's All: "Jul · Oct · Jan '26 · Apr").
    @Test func aLongRangeLabelsTheQuartersWithTheYearOnJanuary() {
        let all = TrendSeries(of: [], runs: [], over: day("2024-06-02")...day("2026-11-11"), measures: .standard)

        #expect(
            all.months.map(\.text) == [
                "Jul", "Oct", "Jan ’25", "Apr", "Jul", "Oct", "Jan ’26", "Apr", "Jul", "Oct",
            ])
    }

    /// The set a session's est. 1RM comes from, the first on a tie (175 × 2 and 160 × 5 are equal).
    @Test func theTopSetIsTheFirstOfTheBest() {
        let session = ExerciseSession(
            workoutID: UUID(),
            day: day("2026-10-16"),
            sets: [SetValues(pounds: 150, reps: 5), SetValues(pounds: 175, reps: 2), SetValues(pounds: 160, reps: 5)],
            rpe: 8,
            program: "Pillars",
            isDeload: false,
            hasRecord: false,
            measures: .standard)

        #expect(series([session]).readout(of: .session(0)).context == "Top set 175 × 2")
    }

    @Test func aYearLabelsEveryOtherMonth() {
        let year = TrendSeries(of: [], runs: [], over: day("2025-11-12")...day("2026-11-11"), measures: .standard)

        #expect(year.months.map(\.text) == ["Dec", "Feb", "Apr", "Jun", "Aug", "Oct"])
    }
}
