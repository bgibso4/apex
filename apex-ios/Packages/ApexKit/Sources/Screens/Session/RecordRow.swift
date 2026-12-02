import ScreenModels
import SwiftUI

/// One PR of `RecordsCard`: the exercise and the kind of PR in moss at the left, the number at the right.
/// Design: the live demo's `sumPr` (rows 56 high, the kind 2 under the name, 12 between the columns).
struct RecordRow: View {
    let record: WorkoutComplete.Row

    private enum Metric {
        static let height: CGFloat = 56
        static let nameToKind: CGFloat = 2
        static let gap: CGFloat = 12
    }

    var body: some View {
        HStack(spacing: Metric.gap) {
            VStack(alignment: .leading, spacing: Metric.nameToKind) {
                Text(record.name)
                    .font(Tokens.Typography.lead)
                    .foregroundStyle(Tokens.Color.text)
                Text(record.kind)
                    .font(Tokens.Typography.footnote)
                    .foregroundStyle(Tokens.Color.moss)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Text(record.value)
                .font(Tokens.Typography.recordValue)
                .foregroundStyle(Tokens.Color.text)
        }
        .frame(minHeight: Metric.height)
    }
}
