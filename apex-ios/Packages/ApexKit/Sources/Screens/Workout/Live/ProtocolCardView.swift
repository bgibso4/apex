import ScreenModels
import SwiftUI

/// The Warm-up or Post-workout tab: one card with a row per protocol, its name, a line under it and a round tick.
/// Ticking is optional. A tap on the name of a protocol with several steps opens them in place under it (number,
/// movement, dose), and closes them; no chevron. Design: APEX README, "Warm-up and Post-workout tabs"; the live
/// demo's card (`app/live.dc.html`, `r.ex`, `r.open`, `r.steps`).
struct ProtocolCardView: View {
    let rows: [ProtocolRow]
    let tick: (String) -> Void
    let toggleSteps: (String) -> Void

    private enum Metric {
        /// The demo's row: 56 tall (`min-height:56px`, `warmRows` and `postRows`), the name over its line.
        static let rowHeight: CGFloat = 56
        /// The demo's card: `padding:0 6px 0 16px`, so the lines and the ticks run 6 from its right edge.
        static let card = EdgeInsets(top: 0, leading: Tokens.Spacing.cardPaddingHorizontal, bottom: 0, trailing: 6)
        static let nameToLine: CGFloat = 2
        /// The demo's open steps: `padding: 0 10 10 0` under the row; each step `padding: 7px 0`, `gap: 10px`, its
        /// number 14 wide.
        static let stepsTrailing: CGFloat = 10
        static let stepsBottom: CGFloat = 10
        static let stepPadding: CGFloat = 7
        static let stepGap: CGFloat = 10
        static let numberWidth: CGFloat = 14
    }

    var body: some View {
        Card(padding: Metric.card) {
            VStack(spacing: 0) {
                ForEach(Array(rows.enumerated()), id: \.element.name) { index, row in
                    if index > 0 { Hairline() }
                    VStack(spacing: 0) {
                        HStack {
                            name(of: row)
                            SetTick(look: row.isTicked ? .logged : .available) { tick(row.name) }
                                .accessibilityIdentifier("live.protocol.\(row.name)")
                        }
                        // The demo's 350 ms smooth expand in place (motion m6, Locked).
                        GrowsOpen(item: row.isOpen ? row.steps : nil) { steps in
                            stepList(steps)
                        }
                    }
                }
            }
        }
    }

    /// The name and its line, all of the row but the tick: a button only when there are steps to open.
    @ViewBuilder
    private func name(of row: ProtocolRow) -> some View {
        let label = HStack {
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
        }
        .frame(minHeight: Metric.rowHeight)
        .contentShape(Rectangle())
        if row.canOpen {
            Button {
                toggleSteps(row.name)
            } label: {
                label
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("live.protocol.steps.\(row.name)")
        } else {
            label
        }
    }

    private func stepList(_ steps: [ProtocolStep]) -> some View {
        VStack(spacing: 0) {
            ForEach(steps, id: \.number) { step in
                VStack(spacing: 0) {
                    Hairline(color: Tokens.Color.rowLine)
                    HStack(alignment: .firstTextBaseline, spacing: Metric.stepGap) {
                        Text("\(step.number)")
                            .font(Tokens.Typography.eyebrow)
                            .foregroundStyle(Tokens.Color.textMuted)
                            .frame(width: Metric.numberWidth, alignment: .leading)
                        Text(step.movement)
                            .font(Tokens.Typography.value)
                            .foregroundStyle(Tokens.Color.textSoft)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        Text(step.dose)
                            .font(Tokens.Typography.footnote)
                            .foregroundStyle(Tokens.Color.textSecondary)
                    }
                    .padding(.vertical, Metric.stepPadding)
                }
            }
        }
        .padding(.trailing, Metric.stepsTrailing)
        .padding(.bottom, Metric.stepsBottom)
    }
}
