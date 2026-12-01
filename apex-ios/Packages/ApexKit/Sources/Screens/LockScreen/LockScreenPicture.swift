import ScreenModels
import SwiftUI

/// The card as the lock screen shows it, with the Dynamic Island's compact form above, at one moment: what a
/// picture of a face draws. The system draws the card's shape, the island and the wallpaper; this stands in for
/// them with the app's darkest colours, so the pictures show the card's content in its place.
/// Design: docs/decisions/2026-12-01-lock-screen/page.html (`.la`, `.island`).
public struct LockScreenPicture: View {
    private let glance: WorkoutGlance
    private let moment: Date

    /// The page: `.la { left: 14px; right: 14px; border-radius: 24px }`; `.island { gap: 60px; padding: 7px 12px }`.
    private static let side: CGFloat = 14
    private static let corner: CGFloat = 24
    private static let islandGap: CGFloat = 60
    private static let islandPadding = EdgeInsets(top: 7, leading: 12, bottom: 7, trailing: 12)

    public init(glance: WorkoutGlance, at moment: Date) {
        self.glance = glance
        self.moment = moment
    }

    public var body: some View {
        VStack(spacing: Tokens.Spacing.sectionGap) {
            HStack(spacing: Self.islandGap) {
                IslandMark()
                IslandNumber(glance: glance, at: moment)
            }
            .padding(Self.islandPadding)
            .background(Tokens.Color.fieldBase, in: .capsule)
            WorkoutCardView(glance: glance, at: moment)
                .background(WorkoutCardLook.background, in: .rect(cornerRadius: Self.corner))
                .overlay(
                    RoundedRectangle(cornerRadius: Self.corner)
                        .strokeBorder(Tokens.Color.border, lineWidth: 1)
                )
                .padding(.horizontal, Self.side)
            Spacer(minLength: 0)
        }
        .padding(.top, Tokens.Spacing.sectionGap)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Tokens.Color.halo)
    }
}
