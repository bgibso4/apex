import Core
import Training

/// A run as Progress reads it: where it stands today, and the day it ended. Nil for the run the app is on.
package nonisolated struct ProgressRun: Equatable, Sendable {
    let progress: RunProgress
    let endedOn: Day?

    package init(_ progress: RunProgress, endedOn: Day? = nil) {
        self.progress = progress
        self.endedOn = endedOn
    }

    /// The last day anything of it is due: the day it ended, or today.
    var lastDay: Day { endedOn.map { min($0, progress.today) } ?? progress.today }

    /// Its first day to its last; a run not yet begun is its first day alone.
    package var days: ClosedRange<Day> { progress.run.startedOn...max(progress.run.startedOn, lastDay) }
}
