/// What the Run tab pushes (plan 2026-12-03-run-tab, PR 3): Runs from Show all, Trends from the trend tiles.
public enum RunDestination: Hashable {
    case runs
    case trends(RunTrendsModel)
}
