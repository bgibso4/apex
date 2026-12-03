import Core
import Foundation
import ScreenModels
import TestSupport
import Testing
import Training

/// An accessory's Weight graph, as values (plan 2026-12-02-exercise-detail, PR 3; APEX README, "Accessory graph"):
/// a step line of the weight used, a bar of average reps per set per session (or month, quarter, half-year past 45),
/// three even round lines, the change in lb, and a press that picks the nearest bar.
struct WeightSeriesTests {
    private let start = day("2026-10-01")
    private let end = day("2026-10-31")

    /// A session on `date` of sets at `pounds`, one for each count in `reps`.
    private func session(
        _ date: String, _ pounds: Double, reps: [Int] = [12, 12, 12], rpe: Int? = 8, program: String = "Pillars"
    ) -> ExerciseSession {
        ExerciseSession(
            workoutID: UUID(),
            day: day(date),
            sets: reps.map { SetValues(pounds: pounds, reps: $0) },
            rpe: rpe,
            program: program,
            isDeload: false,
            hasRecord: false,
            measures: .standard)
    }

    /// `sessions` the oldest first, given the newest first as the page holds them.
    private func series(
        _ sessions: [ExerciseSession], runs: [ProgressRun] = [], over days: ClosedRange<Day>? = nil
    ) -> WeightSeries {
        WeightSeries(of: sessions.reversed(), runs: runs, over: days ?? start...end, measures: .standard)
    }

    @Test func aBarPerSessionAlongThePeriodAndThoseOutsideItAreLeftOut() {
        let weight = series([
            session("2026-09-20", 30), session("2026-10-01", 30), session("2026-10-16", 35),
            session("2026-10-31", 35), session("2026-11-02", 40),
        ])

        #expect(weight.bars.map(\.start) == [0, 0.5, 1])
        #expect(weight.bars.map(\.end) == [0, 0.5, 1])
        #expect(weight.bars.allSatisfy { $0.isSession })
    }

    /// The line moves only where the weight changes, from the period's start to its end; it is never averaged.
    @Test func theWeightLineStepsOnlyWhereTheWeightChanges() {
        let weight = series([
            session("2026-10-06", 30), session("2026-10-16", 30), session("2026-10-21", 35),
            session("2026-10-26", 35),
        ])

        #expect(
            weight.steps == [
                .init(along: 0, pounds: 30), .init(along: 2.0 / 3, pounds: 35), .init(along: 1, pounds: 35),
            ]
        )
        #expect(weight.bars.map(\.pounds) == [30, 30, 35, 35])
    }

    /// A session's weight is its heaviest set's.
    @Test func aSessionsWeightIsItsHeaviestSet() {
        let mixed = ExerciseSession(
            workoutID: UUID(),
            day: day("2026-10-10"),
            sets: [SetValues(pounds: 30, reps: 12), SetValues(pounds: 35, reps: 10)],
            rpe: 8,
            program: "Pillars",
            isDeload: false,
            hasRecord: false,
            measures: .standard)

        #expect(series([mixed]).steps.first?.pounds == 35)
    }

    /// Three even lines at round weights, the range's middle rounded to the step (the demo's 30, 35, 40 for 32.5 to
    /// 35; 25, 30, 35 for 25 to 35 and 27.5 to 35; a lone 35 in the middle).
    @Test(arguments: [
        ([32.5, 35], [30.0, 35, 40]), ([25, 35], [25, 30, 35]), ([27.5, 35], [25, 30, 35]), ([35], [30, 35, 40]),
        ([40, 75], [40, 60, 80]),
    ])
    func theScaleIsThreeEvenRoundLines(weights: [Double], scale: [Double]) {
        let days = ["2026-10-05", "2026-10-20"]
        let weight = series(zip(days, weights).map { session($0, $1) })

        #expect(weight.scale == scale)
        #expect(weight.level(scale[0]) == 0)
        #expect(weight.level(scale[2]) == 1)
    }

    /// A bar's height runs from the lowest average reps per set in range (the shortest bar) to the highest (full).
    @Test func barsRunFromTheLowestAverageRepsToTheHighest() {
        let weight = series([
            session("2026-10-05", 30, reps: [9, 9]), session("2026-10-10", 30, reps: [12, 12, 11, 11]),
            session("2026-10-15", 30, reps: [12, 12]),
        ])

        #expect(weight.bars.map(\.reps) == [0, 2.5 / 3, 1])
    }

    @Test func barsOfOneCountAreFull() {
        #expect(series([session("2026-10-05", 30), session("2026-10-15", 35)]).bars.map(\.reps) == [1, 1])
    }

    /// The corner: the change in lb from the period's first weight to its last; "Same weight" when none.
    @Test(arguments: [
        (30.0, 32.5, "+2.5 lb", true), (35, 35, "Same weight", false), (35, 30, "−5 lb", false),
    ])
    func theCornerIsTheChangeInPounds(first: Double, last: Double, text: String, isGain: Bool) {
        let weight = series([session("2026-10-05", first), session("2026-10-15", last)])

        #expect(weight.change == PercentChange(text: text, isGain: isGain))
    }

    @Test func aPeriodWithNoSessionHasNoChangeAndNoLatest() {
        let weight = series([session("2026-09-05", 30)])

        #expect(weight.bars.isEmpty)
        #expect(weight.steps.isEmpty)
        #expect(weight.change == nil)
        #expect(weight.latest == TrendReadout(label: "Latest", value: "–", cornerLabel: "", corner: "", context: ""))
    }

    /// Press and drag picks the nearest bar: no snap.
    @Test func aPressPicksTheNearestBar() {
        let weight = series([session("2026-10-01", 30), session("2026-10-16", 30), session("2026-10-31", 35)])

        #expect(weight.pick(at: 70, width: 300) == 0)
        #expect(weight.pick(at: 80, width: 300) == 1)
        #expect(weight.pick(at: 400, width: 300) == 2)
        #expect(series([]).pick(at: 10, width: 300) == nil)
    }

    /// A session's readout: its day, its weight, its program · block, its reps per set and its RPE; at rest the
    /// latest session's.
    @Test func aSessionsReadoutSaysItsDayWeightBlockSetsAndRPE() throws {
        let summit = ProgressRun(
            RunProgress(
                run: ProgramRun(programID: "summit", startedOn: day("2026-06-07")),
                of: try Program.sample("summit"),
                on: day("2026-12-01")),
            endedOn: nil)
        let weight = series(
            [session("2026-06-10", 32.5, reps: [12, 12, 11], rpe: 8), session("2026-06-17", 35, reps: [12, 12, 12])],
            runs: [summit],
            over: day("2026-06-07")...day("2026-06-30"))

        #expect(
            weight.bars[0].readout
                == TrendReadout(
                    label: "Wed, Jun 10",
                    value: "32.5",
                    cornerLabel: "",
                    corner: "",
                    context: "Summit · Base · 12, 12, 11 · RPE 8"))
        #expect(weight.latest.label == "Latest")
        #expect(weight.latest.value == "35")
        #expect(weight.latest.context == "Summit · Base · 3 × 12 · RPE 8")
        #expect(weight.segment(of: 1) == 0)
    }

    /// Outside any run the readout names the session's program; with no RPE it says none.
    @Test func outsideARunTheReadoutNamesTheProgram() {
        let weight = series([session("2026-10-10", 30, reps: [10, 10], rpe: nil, program: "Base")])

        #expect(weight.bars[0].readout.context == "Base · 2 × 10")
    }

    /// Up to 45 sessions in range, a bar each.
    @Test func fortyFiveSessionsKeepABarEach() {
        #expect(series(sessions(45, from: "2026-01-01"), over: day("2026-01-01")...day("2026-03-31")).bars.count == 45)
    }

    /// Past 45 sessions, a bar per month: its extent along the period, its average reps per set, and a readout of
    /// its sessions, average reps and average RPE. Its weight is its last session's, never averaged.
    @Test func pastFortyFiveSessionsABarPerMonth() {
        let many = sessions(44, from: "2026-03-01")
        let november = [
            session("2025-11-10", 25, reps: [10, 11], rpe: 8), session("2025-11-24", 27.5, reps: [12, 12, 10], rpe: 9),
        ]
        let weight = series(november + many, over: day("2025-11-01")...day("2026-10-31"))

        #expect(weight.bars.count < 45)
        #expect(weight.bars.allSatisfy { !$0.isSession })
        let first = weight.bars[0]
        #expect(first.start == 0)
        #expect(first.end == 30.0 / 364)
        #expect(
            first.readout
                == TrendReadout(
                    label: "Nov 2025",
                    value: "27.5",
                    cornerLabel: "",
                    corner: "",
                    context: "Pillars · 2 sessions · avg 11.0 reps · avg RPE 8.5"))
        #expect(weight.latest.context == "Pillars · 3 × 12 · RPE 8")
        #expect(weight.steps.first == .init(along: 0, pounds: 25))
    }

    /// A month whose weight rose after its middle: its dot is on the weight its readout says, its last session's,
    /// not where the line is at the bar's centre (the review of this PR).
    @Test func aBucketsDotIsItsLastSessionsWeight() {
        let november = [session("2025-11-03", 30, reps: [12]), session("2025-11-25", 35, reps: [12])]
        let weight = series(november + sessions(44, from: "2026-03-01"), over: day("2025-11-01")...day("2026-10-31"))

        #expect(weight.bars[0].readout.value == "35")
        #expect(weight.bars[0].pounds == 35)
    }

    /// Past 45 months a bar per quarter; past 45 quarters a bar per half-year.
    @Test func pastFortyFiveMonthsQuartersThenHalfYears() {
        let monthly = (0..<46).map { session(month($0, from: 2020), 30) }
        let quarters = series(monthly, over: day("2020-01-01")...day("2023-10-31"))
        #expect(quarters.bars.count == 16)
        #expect(quarters.bars[0].readout.label == "Jan – Mar 2020")
        #expect(quarters.bars[3].readout.label == "Oct – Dec 2020")

        let longer = (0..<(46 * 3)).map { session(month($0, from: 2000), 30) }
        let halves = series(longer, over: day("2000-01-01")...day("2011-06-30"))
        #expect(halves.bars.count == 23)
        #expect(halves.bars[1].readout.label == "Jul – Dec 2000")
    }

    @Test func aBucketAcrossTwoYearsNamesBoth() {
        let monthly = (0..<47).map { session(month($0, from: 2020), 30) }
        let quarters = series(monthly, over: day("2020-02-01")...day("2023-11-30"))

        #expect(quarters.bars[3].readout.label == "Nov 2020 – Jan 2021")
    }

    /// `count` sessions a day apart from `first`, the oldest first.
    private func sessions(_ count: Int, from first: String) -> [ExerciseSession] {
        (0..<count).map { session(day(first).adding(days: $0).iso, 35) }
    }

    /// "2020-03-15": the 15th of the `offset`th month from January of `year`.
    private func month(_ offset: Int, from year: Int) -> String {
        let (years, month) = offset.quotientAndRemainder(dividingBy: 12)
        return String(format: "%04d-%02d-15", year + years, month + 1)
    }
}
