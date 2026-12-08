import ScreenModels
import SwiftUI

/// A card under Calendar's month (1a as amended by 12b): the eyebrow, the session's name with the grey Moved tag
/// beside it when it was done on another day, its line, and the day's Recovery · Sleep · Strain under a hairline.
/// The heading is `CardHeading`'s, a day's size, with the tag as its trailing view.
/// Design: Calendar Demo (design/export/app/calendar.dc.html, the day card): a run's line's `margin-top:4px`, the
/// footer's `gap:18px;margin-top:12px;padding-top:11px`.
struct CalendarDayCardView: View {
    let card: CalendarDayCard

    private enum Metric {
        static let lineToRun: CGFloat = 4
        static let footerGap: CGFloat = 18
        static let lineToFooter: CGFloat = 12
        static let hairlineToFooter: CGFloat = 11
    }

    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: 0) {
                CardHeading(eyebrow: card.eyebrow, title: card.title, line: card.line, size: .day) {
                    if card.isMoved { Tag(text: "Moved", isQuiet: true) }
                }
                ForEach(Array(card.cardio.enumerated()), id: \.offset) { _, line in
                    CardioLineText(line: line)
                        .font(Tokens.Typography.value)
                        .padding(.top, Metric.lineToRun)
                }
                if let recovery = card.recovery {
                    VStack(alignment: .leading, spacing: Metric.hairlineToFooter) {
                        Hairline()
                        HStack(spacing: Metric.footerGap) {
                            figure("Recovery", recovery.recovery)
                            figure("Sleep", recovery.sleep)
                            figure("Strain", recovery.strain)
                        }
                    }
                    .padding(.top, Metric.lineToFooter)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    /// "Recovery 78%": the label muted, the number bright.
    private func figure(_ label: String, _ value: String) -> some View {
        Text("\(label) \(Text(value).foregroundStyle(Tokens.Color.text))")
            .font(Tokens.Typography.footnote)
            .foregroundStyle(Tokens.Color.textMuted)
    }
}
