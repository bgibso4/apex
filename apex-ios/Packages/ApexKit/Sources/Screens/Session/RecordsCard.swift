import ScreenModels
import SwiftUI

/// A finished workout's PRs: a row an exercise, its name and the kind of PR in moss at the left, the number at the
/// right, under a hairline from the second. Workout complete draws it under its card, each row rising in on the
/// story; Session detail draws it after That day (Ben, 2026-12-01: "the PR section below the recovery, which is
/// very similar to the PR section" of Workout complete).
/// Design: the live demo's Jump to · Workout complete (`sumPr`: rows 56 high, the kind 2 under the name).
struct RecordsCard<Row: View>: View {
    let records: [WorkoutComplete.Row]
    /// Each row as the screen draws it, by its place: Workout complete's rise in one at a time.
    let row: (Int, RecordRow) -> Row

    var body: some View {
        Card(padding: .cardRows) {
            VStack(spacing: 0) {
                ForEach(Array(records.enumerated()), id: \.offset) { index, record in
                    if index > 0 { Hairline() }
                    row(index, RecordRow(record: record))
                }
            }
        }
    }
}

extension RecordsCard where Row == RecordRow {
    /// Each row as it is, with nothing of the screen's.
    init(records: [WorkoutComplete.Row]) {
        self.init(records: records) { _, row in row }
    }
}
