import SwiftUI

/// A pill that is one of several to pick from: grey on the tonal fill, and with the accent's outline and tint
/// once picked. Design: APEX README, "Lists, search, filters" ("pill radius, accent outline + 10% tint when on")
/// and Program actions ("seven day pills (the selected one as a filter pill)"). The height and the two text
/// colours are the overview demo's (design/export/app/program.dc.html).
struct PickPill: View {
    let title: String
    let isPicked: Bool
    let action: () -> Void

    private enum Metric {
        static let height: CGFloat = 40
        static let outline: CGFloat = 1
    }

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(Tokens.Typography.cardName)
                .foregroundStyle(isPicked ? Tokens.Color.pillTextPicked : Tokens.Color.pillText)
                .frame(maxWidth: .infinity, minHeight: Metric.height)
                .background(isPicked ? Tokens.Color.accentTint : Tokens.Color.tonalFill, in: .capsule)
                .overlay {
                    if isPicked {
                        Capsule().strokeBorder(Tokens.Color.accent, lineWidth: Metric.outline)
                    }
                }
                .contentShape(.capsule)
        }
        .buttonStyle(.plain)
    }
}
