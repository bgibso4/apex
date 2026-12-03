import ScreenModels
import SwiftUI

/// The numbers of an exercise's graph card: a value and its unit under its label at the left, a corner at the right
/// (drawn only with something in it), and with a graph the line under them that names what is picked. The est. 1RM
/// card's Now and Best, the Weight card's Latest, and either's readout while its graph is pressed.
/// Design: design/export/app/exercise.dc.html and accessory.dc.html (the numbers' row `min-height:44px;margin:2px 0
/// 10px;gap:10px`, the value and lb `gap:5px`; the line `font-size:11px;margin:-6px 0 10px;min-height:14px`).
struct GraphReadout: View {
    let readout: TrendReadout
    /// "lb", "kg", after the value.
    let unit: String
    /// The line under the numbers is drawn only over a graph.
    let hasGraph: Bool

    private enum Metric {
        static let numbersTop: CGFloat = 2
        static let numbersBottom: CGFloat = 10
        static let numbers: CGFloat = 44
        static let valueToUnit: CGFloat = 5
        static let contextTop: CGFloat = -6
        static let contextBottom: CGFloat = 10
        static let context: CGFloat = 14
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            numbers
                .padding(.top, Metric.numbersTop)
                .padding(.bottom, Metric.numbersBottom)
            if hasGraph {
                Text(readout.context)
                    .font(Tokens.Typography.body)
                    .foregroundStyle(Tokens.Color.textSecondary)
                    .frame(maxWidth: .infinity, minHeight: Metric.context, alignment: .leading)
                    .padding(.top, Metric.contextTop)
                    .padding(.bottom, Metric.contextBottom)
            }
        }
    }

    private var numbers: some View {
        HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 0) {
                label(readout.label)
                HStack(alignment: .firstTextBaseline, spacing: Metric.valueToUnit) {
                    Text(readout.value)
                        .font(Tokens.Typography.readout)
                        .tracking(Tokens.Typography.readoutTracking)
                        .foregroundStyle(Tokens.Color.text)
                    Text(unit)
                        .font(Tokens.Typography.helper)
                        .foregroundStyle(Tokens.Color.textMuted)
                }
            }
            Spacer(minLength: 0)
            if !readout.corner.isEmpty {
                VStack(alignment: .trailing, spacing: 0) {
                    label(readout.cornerLabel)
                    Text(readout.corner)
                        .font(Tokens.Typography.recordValue)
                        .foregroundStyle(Tokens.Color.textSecondary)
                }
            }
        }
        .frame(minHeight: Metric.numbers)
    }

    private func label(_ text: String) -> some View {
        Text(text)
            .font(Tokens.Typography.metricLabel)
            .foregroundStyle(Tokens.Color.textMuted)
    }
}
