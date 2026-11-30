import Core
import Training

/// Where a run of a program stands on a day: what the screen of the active program knows beyond the program
/// itself. Everything here follows from the day the run started (`ProgramRun`) and the day it is.
package nonisolated struct RunProgress: Equatable, Sendable {
    let run: ProgramRun
    let program: Program
    let today: Day

    package init(run: ProgramRun, of program: Program, on today: Day) {
        self.run = run
        self.program = program
        self.today = today
    }

    /// The week the run is in, from 1. Nil before its first day and past its last week.
    package var week: Int? { run.week(on: today, of: program) }

    /// The block the run is in, by its place from 0. Nil outside the run's weeks.
    package var block: Int? { week.flatMap(program.blockIndex(ofWeek:)) }

    /// How week `number` stands: behind the run, the one it is in, or ahead. Before the run's first day every week
    /// is ahead, and past its last week every week is behind.
    package func fill(ofWeek number: Int) -> WeekBar.Fill {
        guard let week else { return today < run.startedOn ? .upcoming : .done }
        if number == week { return .current }
        return number < week ? .done : .upcoming
    }

    /// The days the block at `index` runs: its first week's first day to its last week's last.
    package func days(ofBlock index: Int) -> ClosedRange<Day> {
        let weeks = program.weeks(ofBlock: index)
        return run.firstDay(ofWeek: weeks.lowerBound)...run.firstDay(ofWeek: weeks.upperBound + 1).adding(days: -1)
    }

    /// Where the block at `index` stands, in words: "Week 3 of 5" for the block the run is in, "Starts Sep 7" for
    /// one ahead, "Ended Sep 6" for one behind. The first two are the overview demo's
    /// (design/export/app/program.dc.html); it draws no block behind the run.
    package func line(ofBlock index: Int) -> String {
        let weeks = program.weeks(ofBlock: index)
        if let week, weeks.contains(week) {
            return "Week \(week - weeks.lowerBound + 1) of \(weeks.count)"
        }
        let days = days(ofBlock: index)
        return today < days.lowerBound
            ? "Starts \(days.lowerBound.monthAndDay)" : "Ended \(days.upperBound.monthAndDay)"
    }
}
