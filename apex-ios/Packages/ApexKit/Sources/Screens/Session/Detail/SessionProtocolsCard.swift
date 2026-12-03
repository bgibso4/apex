import ScreenModels
import SwiftUI

/// Protocols on Session detail: each group under its label, a row for each protocol with a circle at its right,
/// moss with a dark check once done, a grey ring if not (session-decisions, Locked "Protocols"). Read only.
/// Design: the demo's card (`padding:12px 16px`; a label's `margin:12px 0 4px`, the first's 0 above; rows 34 high;
/// a 20 px circle, its ring 1.5 px). The name is 14 with no weight of its own: `field`, the
/// nearest token.
struct SessionProtocolsCard: View {
    let groups: [SessionProtocolGroup]

    private enum Metric {
        static let card = EdgeInsets.card(top: 12, bottom: 12)
        static let groupGap: CGFloat = 12
        static let labelToRows: CGFloat = 4
        static let row: CGFloat = 34
        static let circle: CGFloat = 20
        static let ring: CGFloat = 1.5
    }

    var body: some View {
        Card(padding: Metric.card) {
            VStack(alignment: .leading, spacing: Metric.groupGap) {
                ForEach(groups, id: \.label) { group in
                    VStack(alignment: .leading, spacing: 0) {
                        Eyebrow(text: group.label)
                            .padding(.bottom, Metric.labelToRows)
                        ForEach(group.items, id: \.name) { row($0) }
                    }
                }
            }
        }
    }

    private func row(_ item: SessionProtocolGroup.Item) -> some View {
        HStack {
            // The demo's 14/400 (Ben, 2026-12-03: decisions page, card 14).
            Text(item.name)
                .font(Tokens.Typography.protocolName)
                .foregroundStyle(item.isDone ? Tokens.Color.text : Tokens.Color.textSecondary)
            Spacer(minLength: Tokens.Spacing.sectionLabelGap)
            ZStack {
                if item.isDone {
                    Circle().fill(Tokens.Color.moss)
                    Image(systemName: "checkmark")
                        // The demo's 12 px check: a set tick's 14 pt glyph, as heavy, a little smaller.
                        .font(Tokens.Typography.cardName)
                        .imageScale(.small)
                        .foregroundStyle(Tokens.Color.onAccent)
                } else {
                    Circle().strokeBorder(Tokens.Color.textMuted, lineWidth: Metric.ring)
                }
            }
            .frame(width: Metric.circle, height: Metric.circle)
        }
        .frame(height: Metric.row)
    }
}
