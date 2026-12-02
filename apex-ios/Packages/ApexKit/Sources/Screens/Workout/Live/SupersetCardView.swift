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

    /// Instance constants: a generic type cannot hold static ones. The demo's members: 8 apart, and the heading
    /// 10 above the first.
    private let memberGap: CGFloat = 8
    private let headingBelow: CGFloat = 10
    /// The sides trimmed from the card's 16, so the members are a little wider (Ben, issue 152, 8: "without making
    /// it look messy"). The heading lines up with the members' edges.
    private let sides: CGFloat = 10
    /// The demo's rest, 8 before the round (`margin-right:8px`).
    private let restGap: CGFloat = 8
    /// What the rest's room holds, unseen, while none runs: a time of the rest's own size.
    private static var noRest: String { "0:00" }

    var body: some View {
        Card(padding: .card(sides: sides)) {
            VStack(alignment: .leading, spacing: memberGap) {
                HStack {
                    Eyebrow(text: "Superset")
                    Spacer(minLength: 0)
                    heading
                }
                .padding(.bottom, headingBelow - memberGap)
                members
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
            Text(rounds.text)
                .font(Tokens.Typography.value)
                .foregroundStyle(rounds.isDone ? Tokens.Color.moss : Tokens.Color.textMuted)
        }
    }
}
