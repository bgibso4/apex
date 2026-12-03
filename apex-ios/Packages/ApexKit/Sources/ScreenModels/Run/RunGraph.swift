/// One of Trends' five graphs (run-decisions 7b, 27c): its title, its number at the right with its unit, and its
/// chart with its y-axis and months.
public nonisolated struct RunGraph: Equatable, Sendable, Identifiable {
    /// "Distance / week".
    public let title: String
    /// The page's average, or the picked week's; "–" with none.
    public let value: String
    /// "mi", "/mi"; nil where the number has none.
    public let unit: String?
    public let chart: RunChart

    public var id: String { title }
}
