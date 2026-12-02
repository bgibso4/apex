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
        static let textToPrimary: CGFloat = 16
        static let primaryToSecondary: CGFloat = 6
        /// The secondary's tap row reaches this far into the card's bottom padding.
        static let secondaryIntoPadding: CGFloat = 8
    }

    /// The Home demo's 16 all round (`padding:16px`), on every tab: Ben, 2026-12-01, the card sits alike on Home and
    /// the Workout tab (design/README.md, "Decided by Ben"). Every card in Today's place takes it.
    static let padding = EdgeInsets.card(top: 16, bottom: 16)

    var body: some View {
        Card(padding: Self.padding) {
            VStack(alignment: .leading, spacing: 0) {
                CardHeading(eyebrow: card.eyebrow, title: card.title, line: card.line)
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
