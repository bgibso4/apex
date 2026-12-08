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

    /// A disabled one is the whole button dimmed as one layer: the Home demo's check-in Save, `opacity: 0.35` until a
    /// value is picked (design/export/app/home.dc.html).
    static let disabledOpacity = 0.35

    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Tokens.Typography.button)
            .foregroundStyle(Tokens.Color.onAccent)
            .frame(maxWidth: .infinity, minHeight: Tokens.Size.buttonPrimary)
            .background(fill(isPressed: configuration.isPressed), in: shape)
            // Dimmed as one layer, as CSS's `opacity` is: dimmed apart, the fill shows through the dark label and
            // greys it (the check-in's Save before a pick, home.checkIn).
            .compositingGroup()
            .opacity(opacity(isPressed: configuration.isPressed))
            .animation(Tokens.Motion.quick, value: configuration.isPressed)
            .animation(Tokens.Motion.quick, value: isEnabled)
    }

    private func opacity(isPressed: Bool) -> Double {
        if !isEnabled {
            Self.disabledOpacity
        } else if isEarned && isPressed {
            SecondaryButtonStyle.pressedOpacity
        } else {
            1
        }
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
