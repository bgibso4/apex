import SwiftUI

/// The est. 1RM graph's legend, centred as a group under it: Est. 1RM · Best so far · PR, or with no PR in range the
/// best dashed and "No PR in this range" (APEX README, "Est. 1RM graph"). Design: design/export/app/exercise.dc.html
/// (`LegendItem`; the PR's dot 7).
struct TrendLegend: View {
    let hasRecord: Bool

    private enum Metric {
        static let dot: CGFloat = 7
    }

    var body: some View {
        HStack(spacing: TrendStyle.legendSpacing) {
            LegendItem("Est. 1RM") {
                Rectangle()
                    .fill(Tokens.Color.textSoft)
                    .frame(width: TrendStyle.legendSwatch, height: TrendStyle.lineWidth)
            }
            LegendItem("Best so far") {
                Path { path in
                    path.move(to: .zero)
                    path.addLine(to: CGPoint(x: TrendStyle.legendSwatch, y: 0))
                }
                .stroke(
                    Tokens.Color.textSecondary,
                    style: StrokeStyle(lineWidth: TrendStyle.bestWidth, dash: hasRecord ? [] : TrendStyle.dash)
                )
                .frame(width: TrendStyle.legendSwatch, height: TrendStyle.bestWidth)
            }
            if hasRecord {
                LegendItem("PR") {
                    Circle()
                        .fill(Tokens.Color.moss)
                        .frame(width: Metric.dot, height: Metric.dot)
                }
            } else {
                LegendItem("No PR in this range")
            }
        }
        .frame(maxWidth: .infinity)
    }
}
