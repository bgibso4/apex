import SwiftUI

/// The est. 1RM graph's legend, centred as a group under it: Est. 1RM · Best so far · PR, or with no PR in range the
/// best dashed and "No PR in this range" (APEX README, "Est. 1RM graph"). Design: design/export/app/exercise.dc.html
/// (`gap:14px;font-size:11px;font-weight:600`, each swatch 14 wide `gap:5px`, the PR's dot 7).
struct TrendLegend: View {
    let hasRecord: Bool

    private enum Metric {
        static let items: CGFloat = 14
        static let swatchToWord: CGFloat = 5
        static let swatch: CGFloat = 14
        static let dot: CGFloat = 7
    }

    var body: some View {
        HStack(spacing: Metric.items) {
            item("Est. 1RM") {
                Rectangle()
                    .fill(Tokens.Color.textSoft)
                    .frame(width: Metric.swatch, height: TrendStyle.lineWidth)
            }
            item("Best so far") {
                Path { path in
                    path.move(to: .zero)
                    path.addLine(to: CGPoint(x: Metric.swatch, y: 0))
                }
                .stroke(
                    Tokens.Color.textSecondary,
                    style: StrokeStyle(lineWidth: TrendStyle.bestWidth, dash: hasRecord ? [] : TrendStyle.dash)
                )
                .frame(width: Metric.swatch, height: TrendStyle.bestWidth)
            }
            if hasRecord {
                item("PR") {
                    Circle()
                        .fill(Tokens.Color.moss)
                        .frame(width: Metric.dot, height: Metric.dot)
                }
            } else {
                word("No PR in this range")
            }
        }
        .frame(maxWidth: .infinity)
    }

    private func item(_ text: String, @ViewBuilder swatch: () -> some View) -> some View {
        HStack(spacing: Metric.swatchToWord) {
            swatch()
            word(text)
        }
    }

    private func word(_ text: String) -> some View {
        Text(text)
            .font(Tokens.Typography.metricLabel)
            .foregroundStyle(Tokens.Color.textMuted)
    }
}
