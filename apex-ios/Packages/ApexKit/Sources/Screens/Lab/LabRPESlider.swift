#if DEBUG
    import SwiftUI

    /// The RPE row a finished exercise shows, as the Workout session draws it: the eyebrow RPE, a slider from 6 to 10
    /// with five stops and an accent thumb, 6 / 8 / 10 under it, and the rating under the tick column (APEX README,
    /// "Workout session, RPE row"). The lab's stand-in: the system's slider, and the rating shows once touched.
    struct LabRPESlider: View {
        /// Called on every step to another number.
        let stepped: () -> Void
        @State private var rating: Double?

        private static let scale = 6.0...10.0
        private static let marks = [6, 8, 10]

        var body: some View {
            HStack(alignment: .top, spacing: Tokens.Spacing.cardGap) {
                Eyebrow(text: "RPE")
                    .frame(minHeight: Tokens.Size.tapTarget)
                VStack(spacing: 0) {
                    Slider(
                        value: Binding(get: { rating ?? Self.scale.lowerBound }, set: { rating = $0 }),
                        in: Self.scale,
                        step: 1
                    )
                    .tint(Tokens.Color.accent)
                    HStack {
                        ForEach(Self.marks, id: \.self) { mark in
                            Text("\(mark)")
                            if mark != Self.marks.last { Spacer() }
                        }
                    }
                    .font(Tokens.Typography.graphLabel)
                    .foregroundStyle(Tokens.Color.textMuted)
                }
                Text(rating.map { "\(Int($0))" } ?? "")
                    .font(Tokens.Typography.recordValue)
                    .foregroundStyle(Tokens.Color.text)
                    .frame(width: Tokens.Size.tapTarget, height: Tokens.Size.tapTarget)
            }
            .onChange(of: rating) { old, new in
                // The first touch on 6 is no step: the thumb was drawn there.
                if (old ?? Self.scale.lowerBound) != new { stepped() }
            }
        }
    }
#endif
