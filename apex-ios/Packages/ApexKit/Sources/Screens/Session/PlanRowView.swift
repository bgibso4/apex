import ScreenModels
import SwiftUI

/// One row of a session laid out: its name, its amount at the right and, under the amount, the percentage and the
/// RPE cap where the program states them. Design: workout-decisions turn 9b. The measurements are the Workout
/// demo's (design/export/app/workout.dc.html); the name is the design system's row name, which the demo draws a
/// weight lighter.
struct PlanRowView: View {
    let row: PlanRow
    /// A row in a superset is closer to its neighbours.
    var isInSuperset = false

    private enum Metric {
        static let height: CGFloat = 48
        static let heightWithNote: CGFloat = 56
        static let heightInSuperset: CGFloat = 44
        static let nameToAmount: CGFloat = 10
        static let amountToNote: CGFloat = 2
    }

    private var minHeight: CGFloat {
        if isInSuperset { return Metric.heightInSuperset }
        return row.note == nil ? Metric.height : Metric.heightWithNote
    }

    var body: some View {
        HStack(spacing: Metric.nameToAmount) {
            Text(row.name)
                .font(Tokens.Typography.cardName)
                .foregroundStyle(Tokens.Color.text)
                .lineLimit(1)
            Spacer(minLength: 0)
            VStack(alignment: .trailing, spacing: Metric.amountToNote) {
                Text(row.amount)
                    .font(Tokens.Typography.value)
                    .foregroundStyle(row.note == nil ? Tokens.Color.textSecondary : Tokens.Color.textSoft)
                if let note = row.note {
                    Text(note)
                        .font(Tokens.Typography.metricLabel)
                        .foregroundStyle(Tokens.Color.textSecondary)
                }
            }
            .monospacedDigit()
            .lineLimit(1)
            .layoutPriority(1)
        }
        .frame(minHeight: minHeight)
    }
}
