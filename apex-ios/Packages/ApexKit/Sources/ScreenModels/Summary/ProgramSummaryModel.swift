import Core
import OSLog
import Observation
import Training

/// The Program summary's model: a run's report, read once as it is pushed (plan 2026-12-02-program-summary). It is a
/// read-only page with no way to change what it reports, so it does not read again while it is shown.
@Observable public final class ProgramSummaryModel: Identifiable {
    /// The program's name: the page's title, whatever its read did.
    public let title: String
    /// The report, or the failure of the read it comes from: never an empty report.
    public private(set) var page: Loaded<ProgramSummary>
    /// Every rep record shown, "Show fewer" at their foot (`summary.recordsExpanded`); three at first.
    public var recordsExpanded = false
    /// The Recovery card: nil with no source, nothing from it over the run, or a read that failed (logged: context
    /// from outside the app, as Home's card is, never the page's failure).
    public let recovery: RunRecovery?
    /// Pushes a lift's Exercise detail on the path the summary is on. Home sets it.
    var showExercise: (Exercise) -> Void = { _ in }
    /// The program the run is of: the story a replay tells.
    let program: Program
    /// Opens the run's story as a replay over the app. Whoever builds the summary sets it.
    var replays: (ProgramSummaryModel) -> Void = { _ in }

    private static let logger = Logger(subsystem: "com.cadre.apex", category: "ScreenModels")

    /// The summary of the run `progress`, ended on `endedOn` (nil while it is the run the app is on), its workouts
    /// read from `storage` as History reads them (`HistoryEntry`: their numbers, PRs judged against every workout
    /// before each, of any run), its weights in the Weight setting read with them, and its Recovery card from
    /// `recovery`.
    init(
        progress: RunProgress,
        endedOn: Day?,
        storage: any HistoryStorage & UnitsStorage & RunLogStorage,
        programs: [Program],
        recovery: (any RecoverySource)?
    ) {
        title = progress.program.name
        program = progress.program
        self.recovery = recovery.flatMap { Self.recovery(of: progress, endedOn: endedOn, from: $0) }
        let ids = Set(progress.workouts.compactMap(\.id))
        page = .reading("The Program summary", logger: Self.logger) {
            let all = try HistoryEntry.entries(of: storage.history(), programs: programs)
            let workouts = all.filter { $0.record.id.map(ids.contains) ?? false }
            let first = workouts.map(\.record.startedAt).min()
            let earlier = all.filter { entry in first.map { entry.record.startedAt < $0 } ?? false }
            return ProgramSummary(
                progress,
                endedOn: endedOn,
                workouts: workouts,
                earlier: earlier,
                runs: try storage.loggedRuns(),
                measures: Measures(try storage.units()))
        }
    }

    /// "Replay the story": the run's Program review, as a replay (decisions 2026-12-04-past-programs).
    public func replay() {
        replays(self)
    }

    /// A Main lifts, est. 1RM or rep-record row: that lift's Exercise detail (follow-up 2 of the 2026-12-02 export).
    public func open(_ exercise: Exercise) {
        showExercise(exercise)
    }

    /// The run's recovery block by block, each block's days as the run dated them, cut at the day it ended: a block
    /// it never reached has no row.
    private static func recovery(
        of progress: RunProgress, endedOn: Day?, from source: any RecoverySource
    ) -> RunRecovery? {
        let blocks = progress.program.blocks.indices.compactMap { index -> (name: String, days: ClosedRange<Day>)? in
            guard let days = progress.days(ofBlock: index) else { return nil }
            let last = endedOn.map { min($0, days.upperBound) } ?? days.upperBound
            guard days.lowerBound <= last else { return nil }
            return (progress.program.blocks[index].name, days.lowerBound...last)
        }
        do {
            return try RunRecovery(blocks: blocks, source: source)
        } catch {
            let name = source.name
            logger.error(
                "Recovery from \(name, privacy: .public) could not be read: \(String(describing: error), privacy: .public)"
            )
            return nil
        }
    }
}

/// A summary is the screen it was opened as: Home's path holds the model itself.
extension ProgramSummaryModel: nonisolated Hashable {
    public nonisolated static func == (lhs: ProgramSummaryModel, rhs: ProgramSummaryModel) -> Bool { lhs === rhs }
    public nonisolated func hash(into hasher: inout Hasher) { hasher.combine(ObjectIdentifier(self)) }
}
