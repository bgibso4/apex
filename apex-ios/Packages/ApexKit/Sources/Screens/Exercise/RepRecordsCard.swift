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
                ShowAllFoot(action: showAll)
            }
        }
    }
}
