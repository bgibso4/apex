import Core
import OSLog
import Observation
import Training

/// Past programs (issue 285; decisions 2026-12-04-past-programs): every run that has ended, by the year it ended, the
/// newest first, each as its Program summary reports it. Its page is pushed from Progress's Past programs card and
/// from Programs' history button; a card opens that run's summary on the same path.
@Observable public final class PastProgramsModel {
    /// The years, the newest first, or the failure of the read: never an empty list for a read that failed.
    public private(set) var years: Loaded<[PastProgramsYear]>
    /// Pushes a run's summary where the page is. Whoever pushes the page sets it.
    var opens: (ProgramSummaryModel) -> Void = { _ in }
    /// A summary's "Replay the story". `ProgramsModel` sets it.
    var replays: (ProgramSummaryModel) -> Void = { _ in }

    private let storage: any AppStorage
    private let programs: [Program]
    private let today: () -> Day
    private let recovery: (any RecoverySource)?
    private var isStale = false
    private static let logger = Logger(subsystem: "com.cadre.apex", category: "ScreenModels")

    /// The runs ended in `storage`, each of one of `programs` and on `today`; their summaries' Recovery cards from
    /// `recovery`. A run of a program this build lacks is left out, logged, and its workouts with it, so no PR is
    /// judged against them (NEEDS BEN: shown greyed instead).
    init(
        storage: any AppStorage,
        programs: [Program],
        today: @escaping () -> Day,
        recovery: (any RecoverySource)?
    ) {
        self.storage = storage
        self.programs = programs
        self.today = today
        self.recovery = recovery
        years = Self.read(storage, programs, today())
    }

    /// The run that ended last: Progress's card draws it. Nil with none, or a read that failed.
    public var latest: PastRun? {
        if case .loaded(let years) = years { years.first?.runs.first } else { nil }
    }

    /// How many runs have ended: "All past programs · 4".
    public var count: Int {
        if case .loaded(let years) = years { years.reduce(0) { $0 + $1.runs.count } } else { 0 }
    }

    /// A card: that run's Program summary, built as Home builds the summary of the run that ended last.
    public func open(_ run: PastRun) {
        opens(summary(of: run))
    }

    /// Storage changed (the bell): read again when next shown.
    public func storageChanged() { isStale = true }

    /// The page is shown: read again if storage changed since.
    public func appear() {
        guard isStale else { return }
        isStale = false
        years = Self.read(storage, programs, today())
    }

    func summary(of run: PastRun) -> ProgramSummaryModel {
        let summary = ProgramSummaryModel(
            progress: run.ended.progress,
            endedOn: run.ended.endedOn,
            storage: storage,
            programs: programs,
            recovery: recovery
        )
        summary.replays = replays
        return summary
    }

    private static func read(_ storage: any AppStorage, _ programs: [Program], _ today: Day) -> Loaded<
        [PastProgramsYear]
    > {
        .reading("Past programs", logger: logger) {
            let ended = try storage.endedRuns()
            // The PRs of every run judged from one read of History, as the summary judges them, without the runs of
            // a program this build lacks, which are left out here as their cards are.
            let read = try storage.history()
            let known = WorkoutHistory(
                runs: read.runs.filter { run in programs.contains { $0.id == run.run.programID } },
                withoutProgram: read.withoutProgram
            )
            let history = try HistoryEntry.entries(of: known, programs: programs)
            let runs = ended.compactMap { run in
                EndedProgram(run, of: programs, on: today).map { PastRun(id: run.id, $0, history: history) }
            }
            // By the last day each card shows, the store's order kept between equals.
            let placed = runs.enumerated().sorted { ($0.element.lastDay, $1.offset) > ($1.element.lastDay, $0.offset) }
            return PastProgramsYear.years(of: placed.map(\.element))
        }
    }
}

/// A page is the screen it was opened as: a path holds the model itself.
extension PastProgramsModel: nonisolated Hashable {
    public nonisolated static func == (lhs: PastProgramsModel, rhs: PastProgramsModel) -> Bool { lhs === rhs }
    public nonisolated func hash(into hasher: inout Hasher) { hasher.combine(ObjectIdentifier(self)) }
}
