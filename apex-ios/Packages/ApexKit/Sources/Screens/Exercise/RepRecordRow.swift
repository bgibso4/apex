import ScreenModels
import SwiftUI

/// A record's row: its count, its weight, New (or on History what it beat by), its day.
struct RepRecordRow: View {
    let record: RepRecords.Record
    /// History's: what it beat by ("+10" in moss, "First") in New's place.
    var showsGain = false

    private enum Metric {
        static let gap: CGFloat = 10
        static let count: CGFloat = 58
    }

    var body: some View {
        HStack(spacing: Metric.gap) {
            Text(record.repsText)
                .font(Tokens.Typography.value)
                .foregroundStyle(Tokens.Color.textSecondary)
                .frame(width: Metric.count, alignment: .leading)
            HStack(alignment: .firstTextBaseline, spacing: 0) {
                Text(record.weightText)
                    .font(Tokens.Typography.recordValue)
                    .foregroundStyle(record.isStanding ? Tokens.Color.text : Tokens.Color.textMuted)
                Text(" \(record.unit)")
                    .font(Tokens.Typography.metricLabel)
                    .foregroundStyle(Tokens.Color.textMuted)
            }
            if showsGain {
                Text(record.gainText)
                    .font(Tokens.Typography.helper)
                    .foregroundStyle(record.gain == nil ? Tokens.Color.textMuted : Tokens.Color.moss)
            } else if record.isNew {
                NewTag()
            }
            Spacer(minLength: 0)
            Text(record.dayText)
                .font(Tokens.Typography.helper)
                .foregroundStyle(Tokens.Color.textMuted)
        }
    }
}
