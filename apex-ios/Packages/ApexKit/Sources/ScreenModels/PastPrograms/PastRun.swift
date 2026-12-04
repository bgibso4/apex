import Core
import Training

/// A run that has ended, as Past programs lists it (issue 285): every number the Program summary's own, so the list
/// and the summary it opens never disagree.
package nonisolated struct PastRun: Equatable, Sendable {
    let ended: EndedProgram
    /// "Aug 3 – Oct 18", or "Aug 3 – Aug 20 · Ended": the summary's top card's line.
    package let dates: String
    /// The weeks from its first day to its last, pauses included: the summary's and the Program review's count.
    package let weeks: Int
    /// Its PRs: the summary's count, each judged against every workout before it, of any run.
    package let records: Int

    /// `ended`, its PRs judged from `history`, every finished workout there is.
    init(_ ended: EndedProgram, history: [HistoryEntry]) {
        self.ended = ended
        let progress = ended.progress
        dates = ProgramSummary.dates(of: progress, endedOn: ended.endedOn)
        weeks = progress.weeks(endingOn: ProgramSummary.lastDay(of: progress, endedOn: ended.endedOn).day)
        let ids = Set(progress.workouts.compactMap(\.id))
        records = RunRecords.count(of: history.filter { $0.record.id.map(ids.contains) ?? false })
    }

    package var name: String { ended.progress.program.name }
    /// Its sessions done, of those its plan holds: the summary's hero.
    package var done: Int { ended.progress.workouts.count }
    package var planned: Int { ended.progress.sessionCount }
    /// "2026": the year it ended (NEEDS BEN: a run over New Year is its last year's, as its dates end there).
    package var year: String { ended.endedOn.year }
}

/// The runs that ended in one year, the one that ended last first.
package nonisolated struct PastProgramsYear: Equatable, Sendable {
    /// "2026".
    package let year: String
    package let runs: [PastRun]

    /// `runs`, the one that ended last first, by the year each ended.
    static func years(of runs: [PastRun]) -> [Self] {
        var years: [Self] = []
        for run in runs {
            if let last = years.last, last.year == run.year {
                years[years.count - 1] = Self(year: last.year, runs: last.runs + [run])
            } else {
                years.append(Self(year: run.year, runs: [run]))
            }
        }
        return years
    }
}
