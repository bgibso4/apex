import ScreenModels
import SwiftUI

/// One block of the preview's Weeks list: its name and its weeks over a card with a row per week. A week opens in
/// place to its sessions. Design: APEX README, Program preview. The measurements are the preview demo's
/// (design/export/app/preview.dc.html).
struct PreviewBlockCard: View {
    let block: PreviewBlock
    /// The numbers of the weeks that are open.
    let openWeeks: Set<Int>
    let toggle: (Int) -> Void

    private enum Metric {
        /// A label sits this far in from its card's edge.
        static let labelInset: CGFloat = 2
        static let titleToNote: CGFloat = 8
        static let dayColumn: CGFloat = 58
        static let dayToName: CGFloat = 10
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Tokens.Spacing.sectionLabelGap) {
            HStack {
                Eyebrow(text: block.name)
                Spacer()
                Eyebrow(text: block.note)
            }
            .padding(.horizontal, Metric.labelInset)
            Card(form: .rows) {
                VStack(spacing: 0) {
                    ForEach(block.weeks) { week in
                        if week.id != block.weeks.first?.id {
                            Hairline()
                        }
                        row(for: week)
                        if openWeeks.contains(week.number) {
                            sessions(of: week)
                        }
                    }
                }
            }
        }
    }

    /// The whole row opens and closes the week, the chevron turning with it (expand in place: smooth).
    private func row(for week: PreviewBlock.Week) -> some View {
        Button {
            withAnimation(Tokens.Motion.smooth) { toggle(week.number) }
        } label: {
            HStack(spacing: Metric.titleToNote) {
                Text(week.title)
                    .font(Tokens.Typography.cardName)
                    .foregroundStyle(Tokens.Color.text)
                Spacer(minLength: 0)
                Text(week.note)
                    .font(Tokens.Typography.helper)
                Image(systemName: "chevron.down")
                    .font(Tokens.Typography.helper)
                    .rotationEffect(openWeeks.contains(week.number) ? .degrees(180) : .zero)
            }
            .foregroundStyle(Tokens.Color.textMuted)
            .frame(minHeight: Tokens.Size.tapTarget)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }

    private func sessions(of week: PreviewBlock.Week) -> some View {
        ForEach(Array(week.sessions.enumerated()), id: \.offset) { _, session in
            Hairline()
            HStack(spacing: Metric.dayToName) {
                Text(session.day)
                    .font(Tokens.Typography.helper)
                    .foregroundStyle(Tokens.Color.textMuted)
                    .frame(width: Metric.dayColumn, alignment: .leading)
                Text(session.name)
                    .font(Tokens.Typography.cardName)
                    .foregroundStyle(Tokens.Color.text)
                Spacer(minLength: 0)
            }
            .frame(minHeight: Tokens.Size.tapTarget)
        }
    }
}
