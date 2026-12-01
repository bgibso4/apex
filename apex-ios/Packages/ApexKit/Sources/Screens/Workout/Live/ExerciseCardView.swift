import ScreenModels
import SwiftUI

/// An exercise of the live workout: closed, its name and tally on one row that opens it; open, its name, the rest
/// countdown at its right while one runs, the target line, and a row a set on the four fixed columns.
/// Design: the live demo's cards (design/export/app/live.dc.html); APEX README, "set rows", "set ticks".
struct ExerciseCardView: View {
    let card: ExerciseCard
    let isOpen: Bool
    /// "1:42" while a rest this exercise started runs. Tapping it skips the rest.
    let rest: String?
    let open: () -> Void
    let tick: (Int) -> Void
    let skipRest: () -> Void

    private enum Metric {
        /// The demo's closed row: 12 above and under, at least 36 tall.
        static let closedPadding: CGFloat = 12 - Tokens.Spacing.cardPaddingVertical
        static let closedHeight: CGFloat = 36
        static let tallyGap: CGFloat = 8
        static let nameToTarget: CGFloat = 5
        static let targetToHeadings: CGFloat = 10
        static let headingsBelow: CGFloat = 6
        static let rowHeight: CGFloat = 48
        static let columnGap: CGFloat = 12
        static let setColumn: CGFloat = 30
        static let loadColumn: CGFloat = 76
    }

    var body: some View {
        Card {
            if isOpen { opened } else { closed }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("live.exercise.\(card.id)")
    }

    private var closed: some View {
        Button(action: open) {
            HStack(spacing: Metric.tallyGap) {
                Text(card.name)
                    .font(Tokens.Typography.lead)
                    .foregroundStyle(Tokens.Color.textSecondary)
                Spacer(minLength: 0)
                Text(card.isFinished ? "\(card.tally) ✓" : card.tally)
                    .font(Tokens.Typography.value)
                    .foregroundStyle(card.isFinished ? Tokens.Color.moss : Tokens.Color.textSecondary)
            }
            .frame(minHeight: Metric.closedHeight)
            .padding(.vertical, Metric.closedPadding)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }

    private var opened: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .firstTextBaseline) {
                Text(card.name)
                    .font(Tokens.Typography.cardName)
                    .foregroundStyle(Tokens.Color.text)
                Spacer(minLength: 0)
                if let rest {
                    Button(action: skipRest) {
                        Text(rest)
                            .font(Tokens.Typography.cardTitle)
                            .tracking(Tokens.Typography.cardTitleTracking)
                            .foregroundStyle(Tokens.Color.accent)
                    }
                    .buttonStyle(.plain)
                    .transition(.opacity.animation(Tokens.Motion.quick))
                }
            }
            if let target = card.target {
                Text(target)
                    .font(Tokens.Typography.footnote)
                    .foregroundStyle(Tokens.Color.textSecondary)
                    .padding(.top, Metric.nameToTarget)
            }
            headings
                .padding(.top, Metric.targetToHeadings)
                .padding(.bottom, Metric.headingsBelow)
            Hairline()
            ForEach(card.rows, id: \.number) { row in
                setRow(row)
                Hairline()
            }
        }
    }

    private var headings: some View {
        HStack(spacing: Metric.columnGap) {
            Eyebrow(text: "Set").frame(width: Metric.setColumn, alignment: .leading)
            Eyebrow(text: card.loadHeading ?? "").frame(width: Metric.loadColumn, alignment: .leading)
            Eyebrow(text: card.valueHeading ?? "").frame(maxWidth: .infinity, alignment: .leading)
            Color.clear.frame(width: Tokens.Size.tapTarget, height: 1)
        }
    }

    private func setRow(_ row: ExerciseCard.Row) -> some View {
        let numbers: Color =
            switch row.look {
            case .next: Tokens.Color.text
            case .logged: Tokens.Color.textSecondary
            case .available: Tokens.Color.textMuted
            }
        return HStack(spacing: Metric.columnGap) {
            Text("\(row.number)")
                .font(Tokens.Typography.setNumber)
                .foregroundStyle(row.look == .next ? Tokens.Color.textSecondary : Tokens.Color.textMuted)
                .frame(width: Metric.setColumn, alignment: .leading)
            Text(row.load)
                .font(Tokens.Typography.recordValue)
                .foregroundStyle(numbers)
                .frame(width: Metric.loadColumn, alignment: .leading)
            Text(row.value)
                .font(Tokens.Typography.recordValue)
                .foregroundStyle(numbers)
                .frame(maxWidth: .infinity, alignment: .leading)
            SetTick(look: look(row.look)) { tick(row.number) }
                .accessibilityIdentifier("live.set.\(card.id).\(row.number)")
        }
        .frame(minHeight: Metric.rowHeight)
        .animation(Tokens.Motion.quick, value: row.look)
    }

    private func look(_ look: SetLook) -> SetTick.Look {
        switch look {
        case .available: .available
        case .next: .next
        case .logged: .logged
        }
    }
}
