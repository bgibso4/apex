import ScreenModels
import SwiftUI

/// A main lift's tile: its name and change, its est. 1RM, and its line edge to edge at the foot (progress-decisions
/// 11c; r6b for "lb").
/// Design: design/export/app/progress.dc.html (`padding:12px 0 0`, the text `padding:0 12px`, the chart
/// `margin-top:6px`).
struct LiftTileView: View {
    let tile: LiftTile

    private enum Metric {
        static let padding: CGFloat = 12
        /// The name's row to the number: `margin-top:2px`.
        static let nameToValue: CGFloat = 2
        /// The number to its unit: `gap:4px`.
        static let valueToUnit: CGFloat = 4
        static let textToChart: CGFloat = 6
    }

    var body: some View {
        Card(padding: .card(top: Metric.padding, bottom: 0, sides: 0)) {
            VStack(alignment: .leading, spacing: Metric.textToChart) {
                VStack(alignment: .leading, spacing: Metric.nameToValue) {
                    HStack(spacing: 0) {
                        Text(tile.name)
                            .foregroundStyle(Tokens.Color.textSecondary)
                            .lineLimit(1)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        if let change = tile.change {
                            // A gain in moss; a drop stays grey (Locked "Strength comparison").
                            Text(change.text)
                                .foregroundStyle(change.isGain ? Tokens.Color.moss : Tokens.Color.textSecondary)
                        }
                    }
                    .font(Tokens.Typography.helper)
                    HStack(alignment: .firstTextBaseline, spacing: Metric.valueToUnit) {
                        Text(tile.value)
                            .font(Tokens.Typography.readout)
                            // A number counts to its next value when the change is animated.
                            .contentTransition(.numericText())
                            .tracking(Tokens.Typography.readoutTracking)
                            .foregroundStyle(Tokens.Color.text)
                        Text(tile.unit)
                            .font(Tokens.Typography.helper)
                            .foregroundStyle(Tokens.Color.textMuted)
                    }
                }
                .padding(.horizontal, Metric.padding)
                TileLineChart(line: tile.line)
            }
        }
    }
}
