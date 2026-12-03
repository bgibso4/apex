import Core
import Foundation
import Training

/// The Run tab as one read finds it (plan 2026-12-03-run-tab): Last run, the four latest runs under Recent runs with
/// Show all, the four trend tiles, and every run by month for Runs. With no run yet, none of them: the tab says so
/// (NEEDS BEN: the design draws no empty tab).
public nonisolated struct RunPage: Equatable, Sendable {
    /// Nil with no run.
    public let lastRun: LastRun?
    /// The four latest runs.
    public let recent: [RunRow]
    /// "Show all 12": under Recent runs.
    public let showAll: String
    public let tiles: [RunTile]
    /// Every run, by month: the page Show all pushes.
    public let months: [RunMonth]

    /// How many runs Recent runs lists (the demo's four).
    private static let recentCount = 4

    /// Of `runs`, newest first, on `today`, in the units of `measures`.
    init(_ runs: [LoggedRun], today: Day, measures: Measures) {
        lastRun = LastRun(runs, today: today, measures: measures)
        recent = runs.prefix(Self.recentCount).map { RunRow($0, measures: measures) }
        showAll = "Show all \(runs.count)"
        tiles = runs.isEmpty ? [] : RunTile.tiles(of: runs, today: today, measures: measures)
        months = RunMonth.months(of: runs, today: today, measures: measures)
    }
}
