import SwiftUI

/// A row of a list in a card: its name, and a line under it where it has one; at its right an amount, with a unit
/// beside it or a note under it. A session laid out (warm-up, exercises, post-workout) and the Workout tab's Logged
/// today are drawn with it. Design: workout-decisions turn 9b; the measurements are the Workout demo's
/// (design/export/app/workout.dc.html, `row`): `min-height` 48, 56 with a second line, `gap:10px`; the name is the
/// design system's row name, which the demo draws a weight lighter.
struct ListRow: View {
    let name: String
    /// Under the name: "32 min", "Monday’s session · 7:02 AM · 1 h 23 m".
    var line: String?
    /// "4 × 8 · 260 lb", "3 min"; "3.4" with its unit. Nil for none.
    var amount: String?
    /// "mi": beside the amount, which is then white and larger (the demo's `r.u`).
    var unit: String?
    /// Under the amount: "75% · RPE ≤ 7".
    var note: String?
    /// A row in a superset is closer to its neighbours.
    var isInSuperset = false

    private enum Metric {
        static let height: CGFloat = 48
        static let heightWithTwoLines: CGFloat = 56
        static let heightInSuperset: CGFloat = 44
        static let nameToAmount: CGFloat = 10
        static let lines: CGFloat = 2
        static let amountToUnit: CGFloat = 3
    }

    private var minHeight: CGFloat {
        if isInSuperset { return Metric.heightInSuperset }
        return line == nil && note == nil ? Metric.height : Metric.heightWithTwoLines
    }

    var body: some View {
        HStack(spacing: Metric.nameToAmount) {
            VStack(alignment: .leading, spacing: Metric.lines) {
                Text(name)
                    .font(Tokens.Typography.cardName)
                    .foregroundStyle(Tokens.Color.text)
                if let line {
                    Text(line)
                        .font(Tokens.Typography.footnote)
                        .foregroundStyle(Tokens.Color.textSecondary)
                }
            }
            .lineLimit(1)
            Spacer(minLength: 0)
            if let amount {
                VStack(alignment: .trailing, spacing: Metric.lines) {
                    if let unit {
                        HStack(alignment: .firstTextBaseline, spacing: Metric.amountToUnit) {
                            Text(amount)
                                .font(Tokens.Typography.rowAmount)
                                .foregroundStyle(Tokens.Color.text)
                            Text(unit)
                                .font(Tokens.Typography.metricLabel)
                                .foregroundStyle(Tokens.Color.textSecondary)
                        }
                    } else {
                        Text(amount)
                            .font(Tokens.Typography.value)
                            .foregroundStyle(note == nil ? Tokens.Color.textSecondary : Tokens.Color.textSoft)
                    }
                    if let note {
                        Text(note)
                            .font(Tokens.Typography.metricLabel)
                            .foregroundStyle(Tokens.Color.textSecondary)
                    }
                }
                .monospacedDigit()
                .lineLimit(1)
                .layoutPriority(1)
            }
        }
        .frame(minHeight: minHeight)
    }
}
