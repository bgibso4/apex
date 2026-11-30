import Core
import Training

/// Where a run of a program stands on a day: what the screen of the active program knows beyond the program
/// itself. Everything here follows from the run (the day it started, the times it was paused and the days chosen
/// for its week to open on: `ProgramRun`) and the day it is.
package nonisolated struct RunProgress: Equatable, Sendable {
    let run: ProgramRun
    let program: Program
    let today: Day

    package init(run: ProgramRun, of program: Program, on today: Day) {
        self.run = run
        self.program = program
        self.today = today
    }

    /// How a day that is not known yet is written: while a run is paused nothing past the pause has one (APEX
    /// README, Program actions: "Ends shows “—”", and the mock's undated sessions).
    static let undated = "—"

    /// The week the run is in, from 1. Nil before its first day and past its last week. A paused run stays in the
    /// week it was paused in.
    package var week: Int? { run.week(on: today, of: program) }

    /// "Week 3 of 11": the week the run is in, of its program's. Nil outside the run's weeks.
    package var weekOfProgram: String? { week.map { "Week \($0) of \(program.weekCount)" } }

    /// Whether the run is past its last week. It is still the run the app is on until another starts or it is ended
    /// (Program complete is a later segment's). Never before its first day; and a run paused with a session left
    /// stays in the week it was paused in, whatever the day.
    package var isFinished: Bool { week == nil && today >= run.startedOn }

    /// Whether a week of the program follows the one the run is in. Not in its last week, nor outside its weeks.
    package var hasWeekAhead: Bool { week.map { $0 < program.weekCount } ?? false }

    /// The day the run was paused, while it is. Nil when it is not paused.
    package var pausedSince: Day? { run.openPause?.pausedOn }

    /// The block the run is in, by its place from 0. Nil outside the run's weeks.
    package var block: Int? { week.flatMap(program.blockIndex(ofWeek:)) }

    /// The name of the block the run is in. Nil outside the run's weeks, and for a program of one block.
    package var blockName: String? { week.flatMap(program.blockName(ofWeek:)) }

    /// How week `number` stands: behind the run, the one it is in, or ahead. Before the run's first day every week
    /// is ahead, and past its last week every week is behind.
    package func fill(ofWeek number: Int) -> WeekBar.Fill {
        guard let week else { return isFinished ? .done : .upcoming }
        if number == week { return .current }
        return number < week ? .done : .upcoming
    }

    /// The days the block at `index` runs: its first week's first day to its last week's last. Nil while a pause
    /// leaves either undated.
    package func days(ofBlock index: Int) -> ClosedRange<Day>? {
        let weeks = program.weeks(ofBlock: index)
        guard
            let first = run.firstDay(ofWeek: weeks.lowerBound, of: program),
            let last = run.lastDay(ofWeek: weeks.upperBound, of: program)
        else { return nil }
        return first...last
    }

    /// Where the block at `index` stands, in words: "Week 3 of 5" for the block the run is in, "Starts Sep 7" for
    /// one ahead, "Ended Sep 6" for one behind. The first two are the overview demo's
    /// (design/export/app/program.dc.html); it draws no block behind the run. Nil for a block whose days a pause
    /// leaves undated: there is no day to say.
    package func line(ofBlock index: Int) -> String? {
        let weeks = program.weeks(ofBlock: index)
        if let week, weeks.contains(week) {
            return "Week \(week - weeks.lowerBound + 1) of \(weeks.count)"
        }
        guard let days = days(ofBlock: index) else { return nil }
        return today < days.lowerBound
            ? "Starts \(days.lowerBound.monthAndDay)" : "Ended \(days.upperBound.monthAndDay)"
    }
}

nonisolated extension Program {
    /// The name of the block that holds week `number`, for a line that says where a week is. Nil for a program of
    /// one block, which names none (the Home demo's `single`), and for a number that is no week's.
    func blockName(ofWeek number: Int) -> String? {
        guard blocks.count > 1 else { return nil }
        return blockIndex(ofWeek: number).map { blocks[$0].name }
    }
}
