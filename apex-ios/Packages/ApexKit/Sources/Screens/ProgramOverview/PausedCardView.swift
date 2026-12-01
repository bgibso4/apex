import ScreenModels
import SwiftUI

/// The card the overview opens with while its run is paused: "Paused", since when, what comes next, and Resume
/// program as the card's primary button. Design: APEX README, Program actions; overview-decisions, turns 18 and
/// 19 (21d, 21f). The gaps and the card's foot are the overview demo's (design/export/app/program.dc.html).
struct PausedCardView: View {
    let card: PausedCard
    let resume: () -> Void

    private enum Gap {
        static let eyebrowToTitle: CGFloat = 6
        static let titleToLine: CGFloat = 4
        static let textToButton: CGFloat = 16
        /// The demo pads this card 16 at its foot, more than a card's own padding (`padding:14px 16px 16px`).
        static let padding = EdgeInsets.card(bottom: 16)
    }

    var body: some View {
        Card(padding: Gap.padding) {
            VStack(alignment: .leading, spacing: 0) {
                Eyebrow(text: card.eyebrow)
                Text(card.title)
                    .font(Tokens.Typography.screenTitle)
                    .foregroundStyle(Tokens.Color.text)
                    .padding(.top, Gap.eyebrowToTitle)
                if let line = card.line {
                    Text(line)
                        .font(Tokens.Typography.helper)
                        .foregroundStyle(Tokens.Color.textSecondary)
                        .lineLimit(1)
                        .padding(.top, Gap.titleToLine)
                }
                Button(card.resume, action: resume)
                    .buttonStyle(.primary)
                    // For the journey: the menu's item has the same words.
                    .accessibilityIdentifier("overview.resume")
                    .padding(.top, Gap.textToButton)
            }
        }
    }
}
