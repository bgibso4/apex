import SwiftUI

/// A card's Show all, under a hairline: opens the section's own page (exercise turn 9: never expanded in place).
/// Design: design/export/app/exercise.dc.html (`height:44px` 13/600).
struct ShowAllFoot: View {
    let action: () -> Void

    private static let height: CGFloat = 44

    var body: some View {
        Hairline()
        Button("Show all", action: action)
            .buttonStyle(
                DrawnButtonStyle { label in
                    label
                        .font(Tokens.Typography.value)
                        .foregroundStyle(Tokens.Color.textSecondary)
                        .frame(maxWidth: .infinity, minHeight: Self.height)
                })
    }
}
