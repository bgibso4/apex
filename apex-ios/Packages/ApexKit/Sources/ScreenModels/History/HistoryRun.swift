import Training

/// The program run a workout of History was done in, or a run row is grouped in: its stored id (`RunHistory.id`,
/// what History groups by: two runs of one program started on one day are still two), its program and the run.
public nonisolated struct HistoryRun: Equatable, Sendable {
    let id: String
    public let program: Program
    public let run: ProgramRun
}
