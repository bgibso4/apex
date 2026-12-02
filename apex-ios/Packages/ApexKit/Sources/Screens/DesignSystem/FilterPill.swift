import SwiftUI

/// A pill of a group to pick any number from, in its own width: grey on the tonal fill, white with the accent's
/// outline and tint once picked. History's filter and New exercise's Body part (exercises-decisions rHa: "Edit
/// exercise's pills"). Design: the History demo's pill (`height:32px;padding:0 13px`, 13/600).
struct FilterPill: View {
    let title: String
    let isPicked: Bool
    let action: () -> Void

    private enum Metric {
        static let height: CGFloat = 32
        static let padding: CGFloat = 13
        static let outline: CGFloat = 1
    }

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(Tokens.Typography.value)
                .foregroundStyle(isPicked ? Tokens.Color.text : Tokens.Color.textSecondary)
                .padding(.horizontal, Metric.padding)
                .frame(height: Metric.height)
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
