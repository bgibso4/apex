import SwiftUI

/// What a card is about, at its top: an eyebrow, a title with whatever stands beside it (Calendar's Moved tag),
/// and one line under it. The cards with one thing to do (`ActionCardView`), a session's card and Calendar's
/// day card open with it.
/// Design: home-decisions turn 20; the gaps are the Home demo's and the Workout demo's, which draw it alike
/// (design/export/app/home.dc.html, workout.dc.html); a day's are the Calendar demo's (calendar.dc.html, the day
/// card and `o.pv`: the title's `margin-top:5px`, the tag's `gap:8px`).
struct CardHeading<Trailing: View>: View {
    /// The heading's size: a card's (20/800 under a 6 pt gap), or a day's, Calendar's day card and Session
    /// preview's (16/700, the `day-title` token, under a 5 pt gap).
    enum Size {
        case card, day

        var font: Font {
            self == .card ? Tokens.Typography.cardTitle : Tokens.Typography.dayTitle
        }

        /// `day-title` has no tracking of its own.
        var tracking: CGFloat {
            self == .card ? Tokens.Typography.cardTitleTracking : 0
        }

        var eyebrowToTitle: CGFloat {
            self == .card ? Gap.eyebrowToCardTitle : Gap.eyebrowToDayTitle
        }
    }

    let eyebrow: String?
    let title: String
    let line: String?
    var size = Size.card
    @ViewBuilder var trailing: Trailing

    private enum Gap {
        /// The Home and Workout demos' eyebrow-to-title gap.
        static var eyebrowToCardTitle: CGFloat { 6 }
        /// calendar.dc.html, the day card's and `o.pv`'s title `margin-top:5px`.
        static var eyebrowToDayTitle: CGFloat { 5 }
        static var titleToLine: CGFloat { 4 }
        static var titleToTrailing: CGFloat { 8 }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if let eyebrow {
                Eyebrow(text: eyebrow)
                    .padding(.bottom, size.eyebrowToTitle)
            }
            HStack(spacing: Gap.titleToTrailing) {
                Text(title)
                    .font(size.font)
                    .tracking(size.tracking)
                    .foregroundStyle(Tokens.Color.text)
                trailing
            }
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

extension CardHeading where Trailing == EmptyView {
    init(eyebrow: String?, title: String, line: String?, size: Size = .card) {
        self.init(eyebrow: eyebrow, title: title, line: line, size: size) { EmptyView() }
    }
}
