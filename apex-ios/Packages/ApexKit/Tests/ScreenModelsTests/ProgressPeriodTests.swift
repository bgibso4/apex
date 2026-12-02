import Core
import ScreenModels
import TestSupport
import Testing
import Training

/// A chip's pages (progress-decisions, Locked "Paging" and "Period label"; plan 2026-12-02-progress, rules 1 to 4).
/// Today is the demo's, Wednesday 2026-11-11, and the first workout Monday 2025-06-02.
struct ProgressPeriodTests {
    private let today = day("2026-11-11")
    private let first = day("2025-06-02")

    private func periods(_ chip: ProgressChip, runs: [ProgressRun] = []) -> [ProgressPeriod] {
        ProgressPeriod.periods(of: chip, today: today, since: first, runs: runs)
    }

    private func run(_ id: String, from start: String, endedOn: String? = nil) throws -> ProgressRun {
        let run = ProgramRun(programID: id, startedOn: day(start))
        return ProgressRun(
            RunProgress(run: run, of: try Program.sample(id), on: today), endedOn: endedOn.map(day))
    }

    /// 26 weeks back from today, as the demo's dates; a page back ends the day before; the last begins with the
    /// first workout and nothing is behind it.
    @Test func sixMonthsPagesBackToTheFirstWorkout() {
        let pages = periods(.sixMonths)

        #expect(pages.map(\.label) == ["May 13 – Nov 11", "Nov ’25 – May ’26", "Jun ’25 – Nov ’25"])
        #expect(pages[0].days == day("2026-05-13")...today)
        #expect(pages[1].days == day("2025-11-11")...day("2026-05-12"))
        #expect(pages[2].days == first...day("2025-11-10"))
        #expect(pages.allSatisfy { $0.dates == nil })
    }

    @Test func aYearIsFiftyTwoWeeks() {
        let pages = periods(.year)

        #expect(pages.map(\.label) == ["Nov ’25 – Nov ’26", "Jun ’25 – Nov ’25"])
        #expect(pages[0].days == day("2025-11-12")...today)
    }

    @Test func allIsOnePageFromTheFirstWorkout() {
        #expect(periods(.all).map(\.label) == ["Jun ’25 – Nov ’26"])
        #expect(periods(.all).map(\.days) == [first...today])
    }

    /// A page a run, the newest first, named for its program with its dates beside Main lifts; an ended run's days
    /// stop the day it ended.
    @Test func programPagesByRun() throws {
        let runs = [
            try run("pillars", from: "2026-10-26"), try run("foundations", from: "2026-08-03", endedOn: "2026-10-25"),
        ]

        let pages = periods(.program, runs: runs)

        #expect(pages.map(\.label) == ["Pillars", "Foundations"])
        #expect(pages.map(\.dates) == ["Oct 26 – Nov 11", "Aug 3 – Oct 25"])
        #expect(pages[1].days == day("2026-08-03")...day("2026-10-25"))
    }

    /// With nothing done and no program, every chip still has its one page.
    @Test func withNoHistoryEveryChipHasOnePage() {
        for chip in ProgressChip.allCases {
            let pages = ProgressPeriod.periods(of: chip, today: today, since: nil, runs: [])
            #expect(pages.count == 1, "\(chip)")
        }
        #expect(
            ProgressPeriod.periods(of: .program, today: today, since: nil, runs: []).first?.label == "No program"
        )
        #expect(
            ProgressPeriod.periods(of: .sixMonths, today: today, since: nil, runs: []).first?.label
                == "Nov 11 – Nov 11")
    }
}
