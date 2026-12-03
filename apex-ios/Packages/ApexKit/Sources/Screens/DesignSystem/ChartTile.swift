import SwiftUI

/// A trend tile: its label, its number with a word after it, its chart over a hairline, and a line under it. Progress's
/// Training tiles and the Run tab's trend tiles (the two demos draw one tile).
/// Design: design/export/app/progress.dc.html and run.dc.html (`padding:12px 12px 10px`, the number
/// `margin:4px 0 8px;gap:5px`, the line under the chart `margin-top:6px`).
struct ChartTile<Chart: View, Foot: View>: View {
    let title: String
    let value: String
    let unit: String
    @ViewBuilder let chart: Chart
    @ViewBuilder let foot: Foot

    // Instance constants: a generic type cannot hold a static one.
    private let top: CGFloat = 12
    private let bottom: CGFloat = 10
    private let sides: CGFloat = 12
    private let labelToValue: CGFloat = 4
    private let valueToUnit: CGFloat = 5
    private let valueToChart: CGFloat = 8
    private let chartToFoot: CGFloat = 6

    var body: some View {
        Card(padding: .card(top: top, bottom: bottom, sides: sides)) {
            VStack(alignment: .leading, spacing: 0) {
                Eyebrow(text: title)
                HStack(alignment: .firstTextBaseline, spacing: valueToUnit) {
                    Text(value)
                        .font(Tokens.Typography.tileDay)
                        // A number counts to its next value when the change is animated.
                        .contentTransition(.numericText())
                        .foregroundStyle(Tokens.Color.text)
                    Text(unit)
                        .font(Tokens.Typography.helper)
                        .foregroundStyle(Tokens.Color.textMuted)
                }
                .padding(.top, labelToValue)
                .padding(.bottom, valueToChart)
                chart
                Hairline()
                foot
                    .font(Tokens.Typography.body)
                    .foregroundStyle(Tokens.Color.textSecondary)
                    .lineLimit(1)
                    .padding(.top, chartToFoot)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}
