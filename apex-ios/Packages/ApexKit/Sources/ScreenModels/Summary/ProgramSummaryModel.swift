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

    private static let logger = Logger(subsystem: "com.cadre.apex", category: "ScreenModels")

    /// The summary of the run `progress`, ended on `endedOn` (nil while it is the run the app is on), its workouts
    /// read from `storage` as History reads them (`HistoryEntry`: their numbers, PRs judged against every workout
    /// before each, of any run).
    init(progress: RunProgress, endedOn: Day?, storage: HistoryStorage, programs: [Program]) {
        title = progress.program.name
        let ids = Set(progress.workouts.compactMap(\.id))
        page = .reading("The Program summary", logger: Self.logger) {
            let workouts = try HistoryEntry.entries(of: storage.history(), programs: programs)
                .filter { $0.record.id.map(ids.contains) ?? false }
            return ProgramSummary(progress, endedOn: endedOn, workouts: workouts)
        }
    }
}

/// A summary is the screen it was opened as: Home's path holds the model itself.
extension ProgramSummaryModel: nonisolated Hashable {
    public nonisolated static func == (lhs: ProgramSummaryModel, rhs: ProgramSummaryModel) -> Bool { lhs === rhs }
    public nonisolated func hash(into hasher: inout Hasher) { hasher.combine(ObjectIdentifier(self)) }
}
