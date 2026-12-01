import ScreenModels
import SwiftUI

/// The Warm-up or Post-workout tab: one card with a row per protocol, its name, a line under it and a round tick.
/// Ticking is optional. Design: APEX README, "Warm-up and Post-workout tabs"; the live demo's card. A protocol's
/// steps, which a tap opens in place, are not held yet (hand-off note, segment 2e).
struct ProtocolCardView: View {
    let rows: [ProtocolRow]
    let tick: (String) -> Void

    private enum Metric {
        /// The demo's row: 64 tall, the name over its line.
        static let rowHeight: CGFloat = 64
        static let nameToLine: CGFloat = 2
    }

    var body: some View {
        Card(padding: .cardRows) {
            VStack(spacing: 0) {
                ForEach(Array(rows.enumerated()), id: \.element.name) { index, row in
                    if index > 0 { Hairline() }
                    HStack {
                        VStack(alignment: .leading, spacing: Metric.nameToLine) {
                            Text(row.name)
                                .font(Tokens.Typography.lead)
                                .foregroundStyle(Tokens.Color.text)
                            if let line = row.line {
                                Text(line)
                                    .font(Tokens.Typography.value)
                                    .foregroundStyle(Tokens.Color.textSecondary)
                            }
                        }
                        Spacer(minLength: 0)
                        SetTick(look: row.isTicked ? .logged : .available) { tick(row.name) }
                            .accessibilityIdentifier("live.protocol.\(row.name)")
                    }
                    .frame(minHeight: Metric.rowHeight)
                }
            }
        }
    }
}
