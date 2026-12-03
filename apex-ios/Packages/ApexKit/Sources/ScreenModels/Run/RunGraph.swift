/// One of Trends' five graphs (run-decisions 7b, 27c): its title, its number at the right with its unit, and its
/// chart with its y-axis and months, and on three of them a key over the chart.
public nonisolated struct RunGraph: Equatable, Sendable, Identifiable {
    /// "Distance / week".
    public let title: String
    /// The page's average, or the picked week's; "–" with none.
    public let value: String
    /// "mi", "/mi"; nil where the number has none.
    public let unit: String?
    public let chart: RunChart
    /// What a mark is, in the key over the chart beside "4-week average": "each week", or Pain during's "each run";
    /// nil with no key (Runs / week and Pain after: the demo's).
    public let legend: String?

    public var id: String { title }
}
