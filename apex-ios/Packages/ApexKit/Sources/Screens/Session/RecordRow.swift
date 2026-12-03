import ScreenModels
import SwiftUI

/// One PR of `RecordsCard`: the exercise and, in moss under it, the kind of PR and how much it beat the record before
/// by ("5-rep record · +5", as Exercise detail writes a gain), the number at the right.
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
                Text("\(record.kind) · \(record.gain)")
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
