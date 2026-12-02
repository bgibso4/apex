import ScreenModels
import SwiftUI

/// One block of a program's Weeks list: its name and its weeks over a card with a row per week. A week opens in
/// place to its sessions. In a run a week behind it is drawn grey with how many of its sessions are done, and the
/// check once all are; the one it is in says so in the accent.
/// Design: APEX README, Program preview and Program overview. The measurements are the two demos'
/// (design/export/app/preview.dc.html, program.dc.html).
struct WeeksBlockCard: View {
    let block: WeeksBlock
    /// The numbers of the weeks that are open.
    let openWeeks: Set<Int>
    let toggle: (Int) -> Void
    let openSession: (SessionLine.ID) -> Void

    private enum Metric {
        static let titleToNote: CGFloat = 8
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Tokens.Spacing.sectionLabelGap) {
            SectionLabel(text: block.name, note: block.note)
            Card(padding: .cardRows) {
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
    private func row(for week: WeeksBlock.Week) -> some View {
        Button {
            withAnimation(Tokens.Motion.smooth) { toggle(week.number) }
        } label: {
            HStack(spacing: Metric.titleToNote) {
                HStack(alignment: .firstTextBaseline, spacing: 0) {
                    Text(week.title)
                        .font(Tokens.Typography.cardName)
                        .foregroundStyle(week.fill == .done ? Tokens.Color.textSecondary : Tokens.Color.text)
                    if week.isDeload {
                        DeloadTag()
                    }
                }
                Spacer(minLength: 0)
                Text(week.note)
                    .font(Tokens.Typography.helper)
                    .monospacedDigit()
                    .foregroundStyle(week.fill == .current ? Tokens.Color.accent : Tokens.Color.textMuted)
                if week.isDone {
                    DoneCheck()
                }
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

    private func sessions(of week: WeeksBlock.Week) -> some View {
        ForEach(week.sessions) { session in
            Hairline()
            SessionRow(line: session, open: openSession)
        }
    }
}
