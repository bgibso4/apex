import SwiftUI

/// Add set, as an edit view draws it: full width, 40 high, the accent at a tenth (session-decisions, turn 9a,
/// Locked; the demo's `height:40px`). Edit session's card and the live card in Edit sets (plan 2026-12-03-edit-sets).
struct AddSetButton: View {
    static let height: CGFloat = 40
    let action: () -> Void

    var body: some View {
        Button("Add set", systemImage: "plus", action: action)
            .buttonStyle(
                DrawnButtonStyle { label in
                    label
                        .font(Tokens.Typography.buttonSecondary)
                        .foregroundStyle(Tokens.Color.accent)
                        .frame(maxWidth: .infinity, minHeight: Self.height)
                        .background(Tokens.Color.accentTint, in: RoundedRectangle(cornerRadius: Tokens.Radius.card))
                })
    }
}
