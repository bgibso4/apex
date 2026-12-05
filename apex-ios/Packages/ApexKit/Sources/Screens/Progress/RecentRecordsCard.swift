import ScreenModels
import SwiftUI

/// Recent PRs: the page's records, the newest first, three until Show all N opens the rest in place; open, Show
/// fewer is at the foot and at the label's right (progress-decisions 28a; r3c for a row).
/// Design: design/export/app/progress.dc.html (`padding:2px 16px 0` over a 44 px foot, `2px 16px` with none; a row
/// `min-height:48px;gap:10px`, its line `margin-top:1px`).
struct RecentRecordsCard: View {
    let records: [RecentRecord]
    /// "Show all 7" or "Show fewer"; nil with nothing more to show.
    let foot: String?
    let toggle: () -> Void
    /// A row opens the workout that set it, as Exercise detail's session rows do (the system's plain press).
    let open: (RecentRecord) -> Void

    private enum Metric {
        static let top: CGFloat = 2
        static let row: CGFloat = 48
        static let gap: CGFloat = 10
        static let nameToLine: CGFloat = 1
        static let foot: CGFloat = 44
    }

    var body: some View {
        Card(padding: .card(top: Metric.top, bottom: foot == nil ? Metric.top : 0)) {
            VStack(spacing: 0) {
                ForEach(records) { record in
                    if record.id != records.first?.id { Hairline() }
                    Button {
                        open(record)
                    } label: {
                        row(record)
                    }
                    .buttonStyle(.plain)
                }
                if let foot {
                    Hairline()
                    Button(foot, action: toggle)
                        .buttonStyle(
                            DrawnButtonStyle { label in
                                label
                                    .font(Tokens.Typography.value)
                                    .foregroundStyle(Tokens.Color.textSecondary)
                                    .frame(maxWidth: .infinity, minHeight: Metric.foot)
                            })
                }
            }
        }
    }

    private func row(_ record: RecentRecord) -> some View {
        HStack(spacing: Metric.gap) {
            VStack(alignment: .leading, spacing: Metric.nameToLine) {
                Text(record.name)
                    .font(Tokens.Typography.cardName)
                    .foregroundStyle(Tokens.Color.text)
                    .lineLimit(1)
                Text(record.line)
                    .font(Tokens.Typography.helper)
                    .foregroundStyle(Tokens.Color.textMuted)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Text(record.value)
                .font(Tokens.Typography.cardName)
                .foregroundStyle(Tokens.Color.moss)
        }
        .frame(minHeight: Metric.row)
        .contentShape(.rect)
    }
}
