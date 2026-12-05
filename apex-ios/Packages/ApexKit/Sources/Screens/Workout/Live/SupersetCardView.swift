import ScreenModels
import SwiftUI

/// A superset as one card (the live demo): the eyebrow Superset with, at its right, the rest after a round while
/// it runs (a tap skips it) and the round it is on, or "✓ 3 rounds" in moss; under it its members, each as a card of its own,
/// one open at a time. Design: design/export/app/live.dc.html, its superset; issue 152, 8.
struct SupersetCardView<Members: View>: View {
    /// "0:42" while the rest after a round runs.
    let restLeft: String?
    let rounds: RoundNote
    let skipRest: () -> Void
    @ViewBuilder let members: Members

    /// Instance constant: a generic type cannot hold a static one. The demo's rest before the round: the heading's
    /// `gap:8px` and the rest's own `margin-right:8px`.
    private let restGap: CGFloat = 8 + 8
    /// What the rest's room holds, unseen, while none runs: a time of the rest's own size.
    private static var noRest: String { "0:00" }

    /// The demo's superset (live.dc.html): a holding card, `padding:10px 8px 8px`, so its members run 8 from its
    /// edges, wider than a card's own content (Ben, issue 152, 8: "without making it look messy"); the heading
    /// inset `padding:0 8px 8px`; the members `gap:6px`.
    var body: some View {
        Card(
            padding: .card(
                top: Tokens.Spacing.supersetPaddingTop,
                bottom: Tokens.Spacing.supersetPaddingBottom,
                sides: Tokens.Spacing.supersetPaddingSides
            ),
            kind: .holding
        ) {
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    Eyebrow(text: "Superset")
                    Spacer(minLength: 0)
                    heading
                }
                .padding(.horizontal, Tokens.Spacing.supersetHeadingInset)
                .padding(.bottom, Tokens.Spacing.supersetHeadingBelow)
                VStack(alignment: .leading, spacing: Tokens.Spacing.supersetMemberGap) {
                    members
                }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("live.superset")
    }

    /// The rest's room, always laid out and unseen with none running, then the round, as the demo draws them
    /// (`opacity:{{ ssRestOp }}`): a rest that shows moves nothing (the review of #193).
    private var heading: some View {
        HStack(spacing: restGap) {
            Button(action: skipRest) {
                Text(restLeft ?? Self.noRest)
                    .font(Tokens.Typography.supersetRest)
                    .foregroundStyle(Tokens.Color.accent)
            }
            .buttonStyle(.plain)
            .disabled(restLeft == nil)
            .opacity(restLeft == nil ? 0 : 1)
            .animation(Tokens.Motion.quick, value: restLeft == nil)
            .accessibilityIdentifier("live.superset.rest")
            // The demo's round: `font-size:11px; font-weight:600`.
            Text(rounds.text)
                .font(Tokens.Typography.metricLabel)
                .foregroundStyle(rounds.isDone ? Tokens.Color.moss : Tokens.Color.textMuted)
        }
    }
}
