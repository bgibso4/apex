import ScreenModels
import SwiftUI

/// Centred stats side by side: the value over its label, a hairline between columns. A card's foot (`StatRow`) and
/// Progress's hero card are both made of them.
/// Design: APEX README, Programs ("centred stats"); the gap and the label's size are the Library demo's
/// (design/export/app/library.dc.html), and the Progress demo's hero cells are the same (15/700 over 11/600, r7b).
struct StatCells: View {
    let stats: [Stat]

    private static let valueToLabel: CGFloat = 2

    var body: some View {
        HStack(spacing: 0) {
            ForEach(stats, id: \.label) { stat in
                VStack(spacing: Self.valueToLabel) {
                    Text(stat.value)
                        .font(Tokens.Typography.recordValue)
                        // A number counts to its next value when the change is animated.
                        .contentTransition(.numericText())
                        .foregroundStyle(Tokens.Color.text)
                    Text(stat.label)
                        .font(Tokens.Typography.metricLabel)
                        .foregroundStyle(Tokens.Color.textMuted)
                }
                .frame(maxWidth: .infinity)
                .overlay(alignment: .leading) {
                    if stat != stats.first {
                        Hairline(.vertical)
                    }
                }
            }
        }
    }
}
