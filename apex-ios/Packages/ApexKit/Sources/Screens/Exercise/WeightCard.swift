import ScreenModels
import SwiftUI

/// An accessory's graph card, Weight in place of est. 1RM (APEX README, "Accessory graph"): the change in its unit at its
/// right ("Same weight" with none), Latest and its line, and the graph. While the graph is pressed, the numbers are
/// the picked session's or month's readout. No "What is" row: the demo has none.
/// Design: design/export/app/accessory.dc.html, the Weight card (`padding:14px 16px 12px`; the change
/// `font-size:13px;font-weight:600`, a gain `#6CA383`, Same weight `#7C7E86`).
struct WeightCard: View {
    let weight: WeightSeries
    @State private var pick: Int?

    private enum Metric {
        static let padding = EdgeInsets.card(top: 14, bottom: 12)
    }

    var body: some View {
        Card(padding: Metric.padding) {
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    Eyebrow(text: "Weight")
                    Spacer(minLength: 0)
                    if let change = weight.change {
                        Text(change.text)
                            .font(Tokens.Typography.value)
                            .foregroundStyle(change.isGain ? Tokens.Color.moss : Tokens.Color.textMuted)
                    }
                }
                GraphReadout(readout: readout, unit: weight.unit, hasGraph: true)
                WeightChart(series: weight, pick: $pick)
            }
        }
    }

    private var readout: TrendReadout {
        guard let pick, weight.bars.indices.contains(pick) else { return weight.latest }
        return weight.bars[pick].readout
    }
}
