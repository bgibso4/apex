import SwiftUI

/// What a card is about, at its top: an eyebrow, a title, and one line under it. The cards with one thing to do
/// (`ActionCardView`) and a session's card open with it.
/// Design: home-decisions turn 20; the gaps are the Home demo's and the Workout demo's, which draw it alike
/// (design/export/app/home.dc.html, workout.dc.html).
struct CardHeading: View {
    /// The title's size: a card's (20/800), or a day's, as Session preview's card draws it (16/700, the Calendar
    /// demo's `o.pv.title`, as Calendar's day card).
    enum Size {
        case card, day
    }

    let eyebrow: String?
    let title: String
    let line: String?
    var size = Size.card

    private enum Gap {
        static let eyebrowToTitle: CGFloat = 6
        static let titleToLine: CGFloat = 4
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if let eyebrow {
                Eyebrow(text: eyebrow)
                    .padding(.bottom, Gap.eyebrowToTitle)
            }
            Text(title)
                .font(size == .card ? Tokens.Typography.cardTitle : Tokens.Typography.dayTitle)
                .tracking(size == .card ? Tokens.Typography.cardTitleTracking : 0)
                .foregroundStyle(Tokens.Color.text)
            if let line {
                Text(line)
                    .font(Tokens.Typography.value)
                    .foregroundStyle(Tokens.Color.textSecondary)
                    .monospacedDigit()
                    .padding(.top, Gap.titleToLine)
            }
        }
    }
}
