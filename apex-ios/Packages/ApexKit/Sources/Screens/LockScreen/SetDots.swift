import ScreenModels
import SwiftUI

/// A dot per set of the exercise he is in: done white, the next blue, to come grey (layout 5, issue 153).
struct SetDots: View {
    let dots: [WorkoutGlance.Dot]

    /// The page Ben chose on: `.la .dots { gap: 5px } .la .dots i { width: 8px; height: 8px }`.
    private static let size: CGFloat = 8
    private static let gap: CGFloat = 5

    var body: some View {
        HStack(spacing: Self.gap) {
            ForEach(Array(dots.enumerated()), id: \.offset) { _, dot in
                Circle()
                    .fill(color(dot))
                    .frame(width: Self.size, height: Self.size)
            }
        }
    }

    private func color(_ dot: WorkoutGlance.Dot) -> Color {
        switch dot {
        case .done: Tokens.Color.text
        case .next: Tokens.Color.accent
        case .toCome: Tokens.Color.ringPlanned
        }
    }
}
