/// A Progress tile's sparkline (Avg RPE): one value per week or month, and its dashed average (mock
/// `prog_training_6M.png`).
nonisolated struct SparkSeries: Sendable, Equatable {
    let values: [Double]

    var average: Double { values.isEmpty ? 0 : values.reduce(0, +) / Double(values.count) }

    /// The scale: the values' span with a quarter of it spare above and below, so the line never touches the edge.
    var domain: ClosedRange<Double> {
        let low = values.min() ?? 0
        let high = values.max() ?? 1
        let spare = max((high - low) / 4, 0.1)
        return (low - spare)...(high + spare)
    }

    /// Each value placed in the domain, 0 at the foot and 1 at the top.
    var normalized: [Double] {
        let domain = domain
        return values.map { ($0 - domain.lowerBound) / (domain.upperBound - domain.lowerBound) }
    }
}
