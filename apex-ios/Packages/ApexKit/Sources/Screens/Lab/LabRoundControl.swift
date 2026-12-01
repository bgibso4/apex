#if DEBUG
    import SwiftUI

    /// A timed set's ▶ or ■ on the set you are on: the set tick's circle with the next set's 2 px accent ring and
    /// faint accent tint (APEX README, "Workout session, set ticks" and "timed sets"), in a 44 pt tap area.
    struct LabRoundControl: View {
        let symbol: String
        let action: () -> Void

        /// The set tick's circle and the next set's ring, from the README.
        private static let diameter: CGFloat = 28
        private static let ringWidth: CGFloat = 2

        var body: some View {
            Button(action: action) {
                ZStack {
                    Circle().fill(Tokens.Color.accentTint)
                    Circle().strokeBorder(Tokens.Color.accent, lineWidth: Self.ringWidth)
                    Image(systemName: symbol)
                        .font(Tokens.Typography.eyebrow)
                        .foregroundStyle(Tokens.Color.accent)
                        .contentTransition(.opacity)
                }
                .frame(width: Self.diameter, height: Self.diameter)
                .frame(width: Tokens.Size.tapTarget, height: Tokens.Size.tapTarget)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
        }
    }
#endif
