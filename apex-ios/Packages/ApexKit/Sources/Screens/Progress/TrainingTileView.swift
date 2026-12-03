import ScreenModels
import SwiftUI

/// One of Training's four tiles: its label, the range average, its chart over a hairline, and what this week has
/// so far (progress-decisions, Locked "Training tiles"; r2c for the number), drawn as every trend tile is
/// (`ChartTile`).
struct TrainingTileView: View {
    let tile: TrainingTile

    var body: some View {
        ChartTile(title: tile.title, value: tile.value, unit: tile.unit) {
            switch tile.chart {
            case .bars(let bars): BarsChart(bars: bars)
            case .spark(let series): SparkChart(series: series)
            }
        } foot: {
            // A tile with no week to say keeps the line's room, so the four stay one height.
            Text(tile.line ?? " ")
        }
    }
}
