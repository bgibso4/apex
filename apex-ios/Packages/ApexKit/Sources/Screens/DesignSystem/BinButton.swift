import SwiftUI

/// A grey bin in a 40-point tonal square, the trash an edit view puts beside what it takes away
/// (session-decisions, turn 9a, Locked: "the trash 40 square, `tonalFill`, `textSecondary`"). Edit session's
/// remove-exercise trash and a set's bin in Edit sets (plan 2026-12-03-edit-sets).
struct BinButton: View {
    let title: String
    let action: () -> Void

    var body: some View {
        Button(title, systemImage: "trash", action: action)
            .labelStyle(.iconOnly)
            .buttonStyle(
                DrawnButtonStyle { label in
                    label
                        .font(Tokens.Typography.lead)
                        .foregroundStyle(Tokens.Color.textSecondary)
                        .frame(width: AddSetButton.height, height: AddSetButton.height)
                        .background(Tokens.Color.tonalFill, in: RoundedRectangle(cornerRadius: Tokens.Radius.card))
                })
    }
}
