import Core
import ScreenModels
import TestSupport
import Testing
import Training

/// A lift's est. 1RM and its change (plan 2026-12-02-progress, rules 5 to 9; progress-decisions, Locked "Strength
/// comparison").
struct ProgressStrengthTests {
    private let today = day("2026-11-11")

    private func sessions(_ values: KeyValuePairs<String, Double>) -> LiftSessions {
        LiftSessions(values.map { LiftSessions.Session(day: day($0.key), pounds: $0.value) })
    }

    private func page(_ chip: ProgressChip, _ index: Int = 0, first: String, runs: [ProgressRun] = []) -> ProgressPeriod
    {
        ProgressPeriod.periods(of: chip, today: today, since: day(first), runs: runs)[index]
    }

    private func run(from start: String, endedOn: String? = nil, on today: String) throws -> ProgressRun {
        let run = ProgramRun(programID: "pillars", startedOn: day(start))
        return ProgressRun(
            RunProgress(run: run, of: try Program.sample("pillars"), on: day(today)), endedOn: endedOn.map(day))
    }

    /// The mean of the best three sessions in the days; of what there is with fewer; nothing with none.
    @Test func anEstimatedMaxIsTheMeanOfTheBestThreeSessions() {
        let lift = sessions(["2026-06-01": 300, "2026-07-01": 330, "2026-08-01": 310, "2026-09-01": 320])

        #expect(lift.estimatedMax(in: day("2026-05-13")...today) == 320)
        #expect(lift.estimatedMax(in: day("2026-08-15")...today) == 320)
        #expect(lift.estimatedMax(in: day("2026-10-01")...today) == nil)
    }

    /// 6M and 1Y: the best three in the page against the best three before it.
    @Test func aTimeChipComparesWithTheBestThreeBeforeThePage() {
        let lift = sessions([
            "2026-02-01": 280, "2026-03-01": 290, "2026-04-01": 300,
            "2026-06-01": 300, "2026-07-01": 330, "2026-08-01": 310, "2026-09-01": 320,
        ])

        let change = lift.change(on: .sixMonths, over: page(.sixMonths, first: "2026-02-01"), runs: [])

        #expect(change.map(PercentChange.init) == PercentChange(text: "+10%", isGain: true))
    }

    /// A drop is written with its sign and is never a gain; no change is "0%".
    @Test func aDropIsNotAGain() {
        #expect(PercentChange(-0.034) == PercentChange(text: "−3%", isGain: false))
        #expect(PercentChange(0.004) == PercentChange(text: "0%", isGain: false))
    }

    /// Review focus 1: trained in the page and never before it, there is nothing to compare with.
    @Test func withNothingBeforeThePageThereIsNoChange() {
        let lift = sessions(["2026-06-01": 300, "2026-07-01": 330])

        #expect(lift.change(on: .sixMonths, over: page(.sixMonths, first: "2026-06-01"), runs: []) == nil)
        #expect(sessions([:]).change(on: .year, over: page(.year, first: "2026-06-01"), runs: []) == nil)
    }

    /// All: every session against the best three of the first four (the demo's rule), so it needs a fifth.
    @Test func allComparesWithTheFirstFourSessions() {
        let four: KeyValuePairs = ["2026-01-01": 200.0, "2026-02-01": 210, "2026-03-01": 220, "2026-04-01": 230]
        let five = sessions([
            "2026-01-01": 200, "2026-02-01": 210, "2026-03-01": 220, "2026-04-01": 230, "2026-05-01": 300,
        ])
        let all = page(.all, first: "2026-01-01")

        #expect(sessions(four).change(on: .all, over: all, runs: []) == nil)
        // (300 + 230 + 220) ÷ 3 = 250 against (230 + 220 + 210) ÷ 3 = 220.
        #expect(five.change(on: .all, over: all, runs: []).map(PercentChange.init)?.text == "+14%")
    }

    /// Program, the run the app is on: the block it is in so far, against the last block of that name through the
    /// same number of days into it. Pillars' first block opens the run; Thursday Aug 20 is 17 days into it.
    @Test func theRunTheAppIsOnComparesWithTheSameBlockAtTheSamePoint() throws {
        let runs = [
            try run(from: "2026-08-03", on: "2026-08-20"),
            try run(from: "2026-05-04", endedOn: "2026-07-19", on: "2026-08-20"),
        ]
        let period = ProgressPeriod.periods(of: .program, today: day("2026-08-20"), since: nil, runs: runs)[0]
        let lift = sessions([
            // The earlier run's first block: May 21 is its seventeenth day, so May 27 is past the point.
            "2026-05-06": 300, "2026-05-13": 310, "2026-05-20": 320, "2026-05-27": 400,
            "2026-08-05": 330, "2026-08-12": 340, "2026-08-19": 350,
        ])

        #expect(lift.change(on: .program, over: period, runs: runs).map(PercentChange.init)?.text == "+10%")
        #expect(lift.change(on: .program, over: period, runs: [runs[0]]) == nil)
    }

    /// An earlier page: that run whole against the run before it; the first run has nothing to compare with.
    @Test func anEndedRunComparesWithTheRunBeforeIt() throws {
        let runs = [
            try run(from: "2026-08-03", endedOn: "2026-10-18", on: "2026-11-11"),
            try run(from: "2026-05-04", endedOn: "2026-07-19", on: "2026-11-11"),
        ]
        let pages = ProgressPeriod.periods(of: .program, today: today, since: nil, runs: runs)
        let lift = sessions(["2026-05-06": 300, "2026-06-10": 300, "2026-08-05": 330, "2026-09-12": 330])

        #expect(lift.change(on: .program, over: pages[0], runs: runs).map(PercentChange.init)?.text == "+10%")
        #expect(lift.change(on: .program, over: pages[1], runs: runs) == nil)
    }
}

extension LiftSessions {
    /// The change with a run's sessions told by its days: these tests' runs have no workouts behind them.
    fileprivate func change(on chip: ProgressChip, over period: ProgressPeriod, runs: [ProgressRun]) -> Double? {
        change(on: chip, over: period, runs: runs) { run in
            LiftSessions(sessions.filter { run.days.contains($0.day) })
        }
    }
}
