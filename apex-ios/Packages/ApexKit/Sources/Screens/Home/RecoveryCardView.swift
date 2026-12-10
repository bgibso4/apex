import ScreenModels
import SwiftUI

/// Home's Recovery card: today's score with the 30-day average under it, the seven days' bars with today's lit,
/// and sleep and strain under a hairline, the source named at the right. Two colours only: the bars are grey and
/// today's is the accent, never a wearable's green, yellow or red.
/// Design: home-decisions, the Locked table ("Recovery widget": 6a; "Recovery widget color"); every measurement
/// is the Home demo's (design/export/app/home.dc.html). It opens nothing yet: a tap opens the source's own app
/// (Locked: "Whole card opens the Whoop app"), which comes with the source itself (segment 16). Waiting for its first
/// number, each number is "–" in grey, as the check-in's numeral is until touched, the bars are empty, and the numbers keep a
/// two-digit reading's room, so neither the height nor the bars move when it arrives.
struct RecoveryCardView: View {
    let card: RecoveryCard

    private static let label = "Recovery"
    /// The room a two-digit reading's numbers take (the demo's), which the waiting card keeps.
    private static let readingRoom = (score: "78%", average: "30-day avg 68%")

    private enum Metric {
        static let headerToNumbers: CGFloat = 8
        static let numberToBars: CGFloat = 16
        static let scoreToAverage: CGFloat = 6
        static let barGap: CGFloat = 4
        static let barToLetter: CGFloat = 5
        /// The room a full bar has: a bar is as tall as its score's share of it, so the bars are true to scale.
        static let barRoom: CGFloat = 44
        static let barWidth: CGFloat = 10
        static let barCorner: CGFloat = 3
        static let numbersToHairline: CGFloat = 12
        static let hairlineToFooter: CGFloat = 11
        static let footerGap: CGFloat = 18
    }

    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    Eyebrow(text: Self.label)
                    Spacer(minLength: 0)
                    Text(card.source)
                        .font(Tokens.Typography.metricLabel)
                        .foregroundStyle(Tokens.Color.textMuted)
                }
                HStack(alignment: .bottom, spacing: Metric.numberToBars) {
                    ZStack(alignment: .topLeading) {
                        // Waiting, the column keeps a reading's room, so the bars do not move when it arrives.
                        if card.isWaiting {
                            numbers(score: Self.readingRoom.score, average: Self.readingRoom.average).hidden()
                        }
                        numbers(score: card.score, average: card.average)
                    }
                    .fixedSize()
                    bars
                }
                .padding(.top, Metric.headerToNumbers)
                if card.sleep != nil || card.strain != nil {
                    Hairline()
                        .padding(.top, Metric.numbersToHairline)
                    HStack(spacing: Metric.footerGap) {
                        if let sleep = card.sleep { fact("Sleep", sleep) }
                        if let strain = card.strain { fact("Strain", strain) }
                    }
                    .padding(.top, Metric.hairlineToFooter)
                }
            }
        }
    }

    /// The score with the 30-day average under it.
    private func numbers(score: String, average: String?) -> some View {
        VStack(alignment: .leading, spacing: Metric.scoreToAverage) {
            Text(score)
                .font(Tokens.Typography.recordLarge)
                .tracking(Tokens.Typography.recordLargeTracking)
                .foregroundStyle(numberInk)
            if let average {
                Text(average)
                    .font(Tokens.Typography.statNote)
                    .foregroundStyle(Tokens.Color.textSecondary)
            }
        }
    }

    /// A number's ink: white, or grey while it waits.
    private var numberInk: Color { card.isWaiting ? Tokens.Color.textMuted : Tokens.Color.text }

    /// The seven days, oldest first: each bar over its day's letter, today's in the accent.
    private var bars: some View {
        HStack(spacing: Metric.barGap) {
            ForEach(Array(card.bars.enumerated()), id: \.offset) { _, bar in
                VStack(spacing: Metric.barToLetter) {
                    RoundedRectangle(cornerRadius: Metric.barCorner)
                        .fill(bar.isToday ? Tokens.Color.accent : Tokens.Color.barUpcoming)
                        .frame(width: Metric.barWidth, height: Metric.barRoom * bar.fill)
                        .frame(height: Metric.barRoom, alignment: .bottom)
                    Text(bar.letter)
                        .font(Tokens.Typography.eyebrow)
                        .foregroundStyle(bar.isToday ? Tokens.Color.text : Tokens.Color.textMuted)
                }
                .frame(maxWidth: .infinity)
            }
        }
    }

    /// "Sleep 84%": the name in grey, the number in white.
    private func fact(_ name: String, _ value: String) -> some View {
        HStack(spacing: 0) {
            Text("\(name) ")
                .foregroundStyle(Tokens.Color.textMuted)
            Text(value)
                .foregroundStyle(numberInk)
        }
        .font(Tokens.Typography.footnote)
    }
}
