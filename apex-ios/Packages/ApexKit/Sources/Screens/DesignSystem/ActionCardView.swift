import ScreenModels
import SwiftUI

/// A card with one thing to do now: an eyebrow, a title, one line, the primary button and, under it, a text
/// action. Home's Today card on a workout day, its paused card, Up next and No Active Program.
/// Design: home-decisions turns 13d and 20 (20b, 20c); APEX README, Actions. The gaps are the Home demo's, which
/// draws the four alike (design/export/app/home.dc.html).
struct ActionCardView: View {
    let card: ActionCard
    let primary: () -> Void
    /// The text action under the button. A card with none never calls it.
    var secondary: () -> Void = {}

    private enum Gap {
        static let eyebrowToTitle: CGFloat = 6
        static let titleToLine: CGFloat = 4
        static let textToPrimary: CGFloat = 16
        static let primaryToSecondary: CGFloat = 6
        /// The secondary's tap row reaches this far into the card's bottom padding.
        static let secondaryIntoPadding: CGFloat = 8
    }

    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: 0) {
                if let eyebrow = card.eyebrow {
                    Eyebrow(text: eyebrow)
                        .padding(.bottom, Gap.eyebrowToTitle)
                }
                Text(card.title)
                    .font(Tokens.Typography.cardTitle)
                    .tracking(Tokens.Typography.cardTitleTracking)
                    .foregroundStyle(Tokens.Color.text)
                if let line = card.line {
                    Text(line)
                        .font(Tokens.Typography.value)
                        .foregroundStyle(Tokens.Color.textSecondary)
                        .padding(.top, Gap.titleToLine)
                }
                Button(card.primary, action: primary)
                    .buttonStyle(.primary)
                    .padding(.top, Gap.textToPrimary)
                if let label = card.secondary {
                    Button(label, action: secondary)
                        .buttonStyle(.secondary)
                        .padding(.top, Gap.primaryToSecondary)
                        .padding(.bottom, -Gap.secondaryIntoPadding)
                }
            }
        }
    }
}
