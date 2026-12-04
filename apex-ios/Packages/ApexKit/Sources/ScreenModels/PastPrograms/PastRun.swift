import Core
import Training

/// A run that has ended, as Past programs draws it (issue 285, h-b-list): the Programs card turned to the past, every
/// number its Program summary's own, so the list and the summary it opens never disagree.
public nonisolated struct PastRun: Equatable, Identifiable, Sendable {
    /// The program and the day it started: one program can be run twice, never twice from one day.
    public let id: String
    /// "Aug 3 – Oct 18" as the eyebrow, "Ended early" beside it on a run that stopped short, the name, the weeks in
    /// moss, then Sessions · Weeks · PRs.
    public let card: ProgramCard
    let ended: EndedProgram
    /// Its PRs: the summary's count, each judged against every workout before it, of any run.
    let records: Int

    /// `ended`, its PRs judged from `history`, every finished workout there is.
    init(_ ended: EndedProgram, history: [HistoryEntry]) {
        self.ended = ended
        let progress = ended.progress
        id = "\(progress.program.id) \(progress.run.startedOn.iso)"
        let last = ProgramSummary.lastDay(of: progress, endedOn: ended.endedOn)
        let ids = Set(progress.workouts.compactMap(\.id))
        records = RunRecords.count(of: history.filter { $0.record.id.map(ids.contains) ?? false })
        let weeks = progress.weeks(endingOn: last.day)
        card = ProgramCard(
            past: progress,
            dates: ProgramSummary.range(of: progress, to: last.day),
            endedEarly: last.endedEarly,
            stats: [
                Stat(value: "\(progress.workouts.count) / \(progress.sessionCount)", label: "Sessions"),
                // A run that stopped short says how far it got: "4 of 6" (h-b-list).
                Stat(
                    value: last.endedEarly ? "\(weeks) of \(progress.program.weekCount)" : "\(weeks)",
                    label: "Weeks"),
                Stat(value: "\(records)", label: records == 1 ? "PR" : "PRs"),
            ]
        )
    }

    /// "2026": the year it ended (NEEDS BEN: a run over New Year is its last year's, as its dates end there).
    var year: String { ended.endedOn.year }
}

/// The runs that ended in one year, the one that ended last first.
public nonisolated struct PastProgramsYear: Equatable, Identifiable, Sendable {
    /// "2026".
    public let year: String
    public let runs: [PastRun]

    public var id: String { year }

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
