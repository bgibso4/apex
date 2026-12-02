import ScreenModels
import SwiftUI

/// Home's check-in card, above Today: the due card (blue-tinted, a blue border), "● Check-in due" in blue, the
/// question, the workout it asks about in grey, and Rate in blue at its right (text, not a button: the whole card
/// is one). Its dot pulses once as it arrives (turns 32 and 34: "one brief pulse may announce something newly due").
/// Design: the Home demo's check-in (design/export/app/home.dc.html, `data-anim="ck"`), whose measurements these are.
struct CheckInCardView: View {
    let card: CheckInCard
    /// How long after it appears the pulse waits: until its place has opened. Kept as it was when the card first
    /// appeared: Home's arrival ends in the update after, and the pulse must still wait for it.
    @State private var pulseWait: TimeInterval

    init(card: CheckInCard, pulseDelay: TimeInterval) {
        self.card = card
        _pulseWait = State(initialValue: pulseDelay)
    }

    private enum Metric {
        /// `padding:12px 16px`.
        static let padding = EdgeInsets.card(top: 12, bottom: 12)
        /// The column's `gap:2px`, the eyebrow's `gap:6px` and its 6 px dot.
        static let lineGap: CGFloat = 2
        static let dotGap: CGFloat = 6
        static let dot: CGFloat = 6
    }

    var body: some View {
        Card(padding: Metric.padding, kind: .due) {
            HStack(spacing: Tokens.Spacing.cardGap) {
                VStack(alignment: .leading, spacing: Metric.lineGap) {
                    HStack(spacing: Metric.dotGap) {
                        dot
                        Text(card.eyebrow)
                            .font(Tokens.Typography.eyebrow)
                            .tracking(Tokens.Typography.eyebrowTracking)
                            .textCase(.uppercase)
                            .foregroundStyle(Tokens.Color.accent)
                    }
                    Text(card.title)
                        .font(Tokens.Typography.cardName)
                        .foregroundStyle(Tokens.Color.text)
                    Text(card.context)
                        .font(Tokens.Typography.body)
                        .foregroundStyle(Tokens.Color.textSecondary)
                        .lineLimit(1)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Text(card.action)
                    .font(Tokens.Typography.cardName)
                    .foregroundStyle(Tokens.Color.accent)
            }
        }
    }

    /// The dot, with the ring the demo's one pulse draws: from the dot's edge out by `check-in-pulse`, fading from
    /// 60% (`box-shadow: 0 0 0 0 rgba(101,155,200,0.6)` to `0 0 0 8px` clear, 900 ms ease-out). With the app's
    /// animations off it has played: nothing is drawn but the dot.
    private var dot: some View {
        Arrives { hasArrived in
            Circle()
                .fill(Tokens.Color.accent)
                .frame(width: Metric.dot, height: Metric.dot)
                .background {
                    Circle()
                        .fill(Tokens.Color.accent)
                        .animation(Tokens.Motion.checkInPulse.delay(pulseWait)) { ring in
                            ring
                                .scaleEffect(hasArrived ? Self.ringScale : 1)
                                .opacity(hasArrived ? 0 : Self.ringStart)
                        }
                }
        }
    }

    /// The ring's start (`0.6`), and its size at the end against the dot's.
    private static let ringStart = 0.6
    private static let ringScale = (Metric.dot + 2 * Tokens.Motion.Distance.checkInPulse) / Metric.dot
}
