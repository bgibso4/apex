import ScreenModels
import SwiftUI

/// The open card's name row: its name, which closes it, and its clock.
extension ExerciseCardView {
    /// What the clock's room holds, unseen, while no clock shows: a time of the clock's own size.
    private static let noClock = "0:00"

    /// The open card's name row. A card's: the name at the top of the clock's 20-pt line (`align-items:flex-start`).
    /// A member's (the demo's superset): a plain one's name alone, since no clock of its own ever runs on it; a
    /// timed one's name and clock centred on a 24-pt row.
    @ViewBuilder var nameRow: some View {
        if !isMember {
            HStack(alignment: .top) {
                nameButton
                clockButton
            }
        } else if card.isClocked {
            // The demo's `gap:12px`, the set columns' own.
            HStack(alignment: .center, spacing: Metric.columnGap) {
                nameButton
                clockButton
            }
            .frame(height: Metric.memberClockRow)
        } else {
            nameButton
        }
    }

    /// The name, which closes the card, as a closed one's opens it (Ben in the gym, 2026-12-01).
    private var nameButton: some View {
        Button(action: actions.close) {
            VStack(alignment: .leading, spacing: Metric.standsForTop) {
                HStack(spacing: Metric.footGap) {
                    Text(card.name)
                        .font(Tokens.Typography.cardName)
                        .foregroundStyle(Tokens.Color.text)
                    if card.standsFor != nil { Tag(text: "Swapped", isQuiet: true) }
                }
                if let standsFor = card.standsFor {
                    Text(standsFor)
                        .font(Tokens.Typography.meta)
                        .foregroundStyle(Tokens.Color.textSecondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("live.name.\(card.id)")
    }

    /// Always laid out, unseen with no clock, as the demo draws it (`opacity:{{ restOp }}`): a clock that shows
    /// takes the room it always had and moves nothing under it (Ben on the phone, 2026-12-01: "it shifts
    /// everything down slightly"). A tap on a rest skips it.
    private var clockButton: some View {
        Button(action: actions.skipRest) {
            HStack(alignment: .firstTextBaseline, spacing: Metric.clockLabelGap) {
                if let label = clock?.label { Eyebrow(text: label) }
                Text(clock?.time ?? Self.noClock)
                    .font(Tokens.Typography.cardTitle)
                    .tracking(Tokens.Typography.cardTitleTracking)
                    .foregroundStyle(Tokens.Color.accent)
                    // Laid out on the demo's 20-pt line, the time still drawn and touched on its own 24-pt one: the
                    // button measures 24 tall, as before the name moved to the top (#384), and a tap 10 pt above it
                    // still skips the rest (measured on the simulator, 2026-12-05).
                    .frame(height: Metric.clockLine)
            }
        }
        .buttonStyle(.plain)
        .disabled(clock?.isRest != true)
        .opacity(clock == nil ? 0 : 1)
        .animation(Tokens.Motion.quick, value: clock == nil)
        .accessibilityIdentifier("live.clock.\(card.id)")
    }
}
