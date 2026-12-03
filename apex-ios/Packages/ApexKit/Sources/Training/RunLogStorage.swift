import Foundation

/// What the Run tab needs from storage: the runs Ben logged, and a way to keep one. The contract is the domain's:
/// the app's database implements it.
public protocol RunLogStorage {
    /// Every logged run, newest first: by its day, then by when it was logged, then by its id.
    func loggedRuns() throws -> [LoggedRun]

    // periphery:ignore - Log a run calls it in the Run tab's second pull request (plan 2026-12-03-run-tab)
    /// Keeps `run`: a new one is added, one already kept (by its id) is changed in place. Throws, writing nothing,
    /// for a run the table refuses (no distance or time, a pain outside 0 to 10, an RPE outside 6 to 10).
    func saveRun(_ run: LoggedRun) throws
}
