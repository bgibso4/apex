import ScreenModels
import SwiftUI

/// What a rest day says, centred: the day, "Rest day", one line, and under a hairline what comes next. Home's
/// Today card on a rest day and the Workout tab's day card both hold it.
/// Design: home-decisions turns 13b and 32b; workout-decisions turn 4 (4a: "wording from Home's rest card"). The
/// gaps are 32b's and the Workout demo's, which agree (design/export/app/workout.dc.html).
struct RestDayText: View {
    let card: RestDayCard
    /// The colour of the line above what comes next: the border of the card it sits in.
    let hairline: Color
    /// Room under the three lines, before the hairline or the card's foot: the Workout demo gives its rest day 4.
    var belowLine: CGFloat = 0

    private enum Metric {
        static let eyebrowToTitle: CGFloat = 8
        static let titleToLine: CGFloat = 6
        static let lineToHairline: CGFloat = 16
        static let hairlineToNext: CGFloat = 12
        static let hairline: CGFloat = 1
    }

    var body: some View {
        VStack(spacing: 0) {
            Eyebrow(text: card.eyebrow)
            Text(card.title)
                .font(Tokens.Typography.readout)
                .tracking(Tokens.Typography.readoutTracking)
                .foregroundStyle(Tokens.Color.text)
                .padding(.top, Metric.eyebrowToTitle)
            Text(card.line)
                .font(Tokens.Typography.value)
                .foregroundStyle(Tokens.Color.textSecondary)
                .padding(.top, Metric.titleToLine)
                .padding(.bottom, belowLine)
            if let next = card.next {
                hairline
                    .frame(height: Metric.hairline)
                    .padding(.top, Metric.lineToHairline)
                    .padding(.bottom, Metric.hairlineToNext)
                HStack(spacing: 0) {
                    Text("\(next.label) · ")
                        .foregroundStyle(Tokens.Color.textMuted)
                    Text(next.name)
                        .foregroundStyle(Tokens.Color.textSecondary)
                }
                .font(Tokens.Typography.helper)
                .lineLimit(1)
            }
        }
        .frame(maxWidth: .infinity)
    }
}
