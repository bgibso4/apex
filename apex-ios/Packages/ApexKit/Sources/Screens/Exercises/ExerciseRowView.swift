import ScreenModels
import SwiftUI

/// A row of All exercises (r2a): the name, the last day under it, the best at the right (`ExerciseCardRow`).
struct ExerciseRowView: View {
    let row: ExerciseRow

    private enum Metric {
        static let unit: CGFloat = 3
    }

    var body: some View {
        ExerciseCardRow(name: row.name, line: row.line) {
            if let best = row.best {
                HStack(alignment: .firstTextBaseline, spacing: Metric.unit) {
                    Text(best.value)
                        .font(Tokens.Typography.recordValue)
                        .foregroundStyle(Tokens.Color.textSecondary)
                    if let unit = best.unit {
                        Text(unit)
                            .font(Tokens.Typography.helper)
                            .foregroundStyle(Tokens.Color.textMuted)
                    }
                }
            }
        }
    }
}
