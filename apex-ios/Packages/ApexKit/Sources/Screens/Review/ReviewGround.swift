import SwiftUI

/// The review's ground: APEX's background under a moss glow, an ellipse 80% of the width and 45% of the height
/// its radii, centred 30% down, fading out by 70% of them (the demo's `radial-gradient(80% 45% at 50% 30%, …)`).
struct ReviewGround: View {
    private static let centre = UnitPoint(x: 0.5, y: 0.3)
    private static let width: CGFloat = 0.8
    private static let height: CGFloat = 0.45
    private static let fadesBy: CGFloat = 0.7

    var body: some View {
        GeometryReader { screen in
            let size = screen.size
            Tokens.Color.fieldBase
                .overlay {
                    EllipticalGradient(
                        colors: [Tokens.Color.reviewGlow, Tokens.Color.reviewGlow.opacity(0)],
                        center: .center,
                        startRadiusFraction: 0,
                        // A fraction of the frame, whose edge is 0.5: the frame is the ellipse's.
                        endRadiusFraction: Self.fadesBy / 2
                    )
                    .frame(width: size.width * Self.width * 2, height: size.height * Self.height * 2)
                    .position(x: size.width * Self.centre.x, y: size.height * Self.centre.y)
                }
        }
        .ignoresSafeArea()
    }
}
