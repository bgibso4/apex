import ScreenModels
import SwiftUI

/// Rep records: a row per record that stands, by count, each opening the workout that set it; no chevrons; then
/// Show all (exercise turn 13c, 16b; exercise-detail-notes, "Rep records").
/// Design: design/export/app/exercise.dc.html (`padding:0 16px`; a row `min-height:48px;gap:10px`, its count
/// `width:58px` 13/600, its weight 15/700 with " lb" 11/600, New a 16 tall moss pill `padding:0 5px` 11/700, its date
/// 12 at the right; Show all `height:44px` 13/600).
struct RepRecordsCard: View {
    let records: [RepRecords.Record]
    let open: (RepRecords.Record) -> Void
    let showAll: () -> Void

    private enum Metric {
        static let row: CGFloat = 48
        static let foot: CGFloat = 44
    }

    var body: some View {
        Card(padding: .card(top: 0, bottom: 0)) {
            VStack(spacing: 0) {
                ForEach(records, id: \.reps) { record in
                    if record.reps != records.first?.reps { Hairline() }
                    Button {
                        open(record)
                    } label: {
                        RepRecordRow(record: record)
                            .frame(minHeight: Metric.row)
                            .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                }
                Hairline()
                Button("Show all", action: showAll)
                    .buttonStyle(.plain)
                    .font(Tokens.Typography.value)
                    .foregroundStyle(Tokens.Color.textSecondary)
                    .frame(maxWidth: .infinity, minHeight: Metric.foot)
                    .contentShape(.rect)
            }
        }
    }
}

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
                Text(" lb")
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

/// "New": a record set in the last two weeks.
/// Design: design/export/app/exercise.dc.html (16 tall, `padding:0 5px`, 11/700 moss on moss at 14%).
struct NewTag: View {
    private static let sidePadding: CGFloat = 5

    var body: some View {
        Text("New")
            .font(Tokens.Typography.eyebrow)
            .foregroundStyle(Tokens.Color.moss)
            .padding(.horizontal, Self.sidePadding)
            .frame(height: Tokens.Size.recordTag)
            .background(Tokens.Color.mossTag, in: Capsule())
            .fixedSize()
    }
}
