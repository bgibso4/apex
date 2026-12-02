import SwiftUI

/// A card's primary action, filled blue: the thing to do now. One per card at most.
/// Design: APEX README, Actions. The pressed fill is the demos' (`style-active` on every blue button).
struct PrimaryButtonStyle: ButtonStyle {
    /// A sheet's action at its foot is a capsule (APEX README, "Workout session, skip sheet": "the blue capsule";
    /// History's Show N sessions: history-decisions, the iOS 27 pass); a card's has the card's corners.
    var isCapsule = false
    /// An earned action is moss, not blue (home-decisions turn 20: the check-in's Save). It has no pressed fill of
    /// its own, so it reads pressed as a text action does.
    var isEarned = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Tokens.Typography.button)
            .foregroundStyle(Tokens.Color.onAccent)
            .frame(maxWidth: .infinity, minHeight: Tokens.Size.buttonPrimary)
            .background(fill(isPressed: configuration.isPressed), in: shape)
            .opacity(isEarned && configuration.isPressed ? SecondaryButtonStyle.pressedOpacity : 1)
            .animation(Tokens.Motion.quick, value: configuration.isPressed)
    }

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: isCapsule ? Tokens.Radius.pill : Tokens.Radius.card)
    }

    private func fill(isPressed: Bool) -> Color {
        if isEarned { Tokens.Color.moss } else if isPressed { Tokens.Color.accentPressed } else { Tokens.Color.accent }
    }
}

extension ButtonStyle where Self == PrimaryButtonStyle {
    static var primary: Self { Self() }
    static var primaryCapsule: Self { Self(isCapsule: true) }
    static var earned: Self { Self(isEarned: true) }
}
