import ScreenModels
import SwiftUI

/// The rows of the Program summary's Body part balance card (summary-decisions 3b, locked: by muscle under each group; turn 5: bars
/// always grey; r5c: the muscles' rows 13/600 in the secondary grey): a row per group, its name, its bar and its
/// working sets, and under it a smaller row per muscle, indented, a hairline between groups. Drawn by hand: the
/// charts technology is Ben's (issue 221). The bars stand in place, as every bar off a program's own screen does
/// (issue 117).
/// Design: design/export/app/summary.dc.html, the Body part balance card, whose padding is the page's card of rows; each
/// measurement below cites its CSS.
struct SummaryBodyPartRows: View {
    let rows: [BodyPartRow]

    private enum Metric {
        /// A row: `gap:10px`, the count `width:36px`.
        static let gap: CGFloat = 10
        static let countWidth: CGFloat = 36
        /// A group's row: `min-height:44px`, its name `width:96px`, its bar `height:6px`.
        static let groupHeight: CGFloat = 44
        static let groupName: CGFloat = 96
        static let groupBar: CGFloat = 6
        /// A muscle's row: `min-height:34px`, its name `width:82px;margin-left:14px`, its bar `height:4px`.
        static let muscleHeight: CGFloat = 34
        static let muscleName: CGFloat = 82
        static let muscleIndent: CGFloat = 14
        static let muscleBar: CGFloat = 4
    }

    var body: some View {
        VStack(spacing: 0) {
            ForEach(Array(rows.enumerated()), id: \.element.id) { index, group in
                if index > 0 { Hairline() }
                row(group, isGroup: true)
                ForEach(group.muscles) { muscle in
                    row(muscle, isGroup: false)
                }
            }
        }
    }

    /// A group's row in the text's ink with the lighter bar, or a muscle's, indented, in grey with the darker one.
    private func row(_ row: BodyPartRow, isGroup: Bool) -> some View {
        HStack(spacing: Metric.gap) {
            Text(row.name)
                .foregroundStyle(isGroup ? Tokens.Color.text : Tokens.Color.textSecondary)
                .lineLimit(1)
                .frame(width: isGroup ? Metric.groupName : Metric.muscleName, alignment: .leading)
                .padding(.leading, isGroup ? 0 : Metric.muscleIndent)
            ShareBar(share: row.share, fill: isGroup ? Tokens.Color.textSecondary : Tokens.Color.textMuted)
                .frame(height: isGroup ? Metric.groupBar : Metric.muscleBar)
            Text("\(row.sets)")
                .foregroundStyle(Tokens.Color.textSecondary)
                .frame(width: Metric.countWidth, alignment: .trailing)
        }
        .font(Tokens.Typography.value)
        .frame(minHeight: isGroup ? Metric.groupHeight : Metric.muscleHeight)
    }
}
