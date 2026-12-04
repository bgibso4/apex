import Core
import OSLog
import Observation
import Training

/// Past programs (issue 285): every run that has ended, by the year it ended, the newest first, each as its Program
/// summary reports it, and that summary to open. Where the list is reached and how it is drawn are Ben's pick (mock
/// pick 4), so there is no way in yet (`build/fix1/plans/past-programs.md`).
@Observable package final class PastProgramsModel {
    /// The years, the newest first, or the failure of the read: never an empty list for a read that failed.
    package private(set) var years: Loaded<[PastProgramsYear]>

    private let storage: any AppStorage
    private let programs: [Program]
    private static let logger = Logger(subsystem: "com.cadre.apex", category: "ScreenModels")

    /// The runs ended in `storage`, each of one of `programs` and on `today`. A run of a program this build lacks is
    /// left out, logged (NEEDS BEN: shown greyed instead).
    package init(storage: any AppStorage, programs: [Program], today: Day) {
        self.storage = storage
        self.programs = programs
        years = .reading("Past programs", logger: Self.logger) {
            let ended = try storage.endedRuns().compactMap { EndedProgram($0, of: programs, on: today) }
            // The PRs of every run judged from one read of History, as the summary judges them.
            let history = try HistoryEntry.entries(of: storage.history(), programs: programs)
            return PastProgramsYear.years(of: ended.map { PastRun($0, history: history) })
        }
    }

    /// The Program summary of `run`, built as Home builds the run that ended last's, its Recovery card from
    /// `recovery`.
    package func summary(of run: PastRun, recovery: (any RecoverySource)?) -> ProgramSummaryModel {
        ProgramSummaryModel(
            progress: run.ended.progress,
            endedOn: run.ended.endedOn,
            storage: storage,
            programs: programs,
            recovery: recovery
        )
    }
}
