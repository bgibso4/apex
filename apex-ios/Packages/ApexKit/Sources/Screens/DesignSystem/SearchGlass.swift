import SwiftUI

/// The search field's glass, as every demo's search field draws it (history.dc.html, exercises.dc.html, live.dc.html: a 16 px box on
/// a 24 grid, a circle of 7 at (11, 11) and `M20 20l-3.6-3.6`, stroke 2.4, round caps). SF Symbols' magnifying
/// glass fills its frame and drew about a quarter larger. Coloured by the field's foreground style.
struct SearchGlass: View {
    private nonisolated enum Metric {
        static let grid: CGFloat = 24
        static let stroke: CGFloat = 2.4
    }

    var body: some View {
        Glass()
            .stroke(
                style: StrokeStyle(lineWidth: Metric.stroke * Tokens.Size.searchGlass / Metric.grid, lineCap: .round)
            )
            .frame(width: Tokens.Size.searchGlass, height: Tokens.Size.searchGlass)
    }

    /// The demo's ring and handle on its 24 grid, scaled to the frame.
    private nonisolated struct Glass: Shape {
        func path(in rect: CGRect) -> Path {
            let scale = CGAffineTransform(scaleX: rect.width / Metric.grid, y: rect.height / Metric.grid)
                .concatenating(CGAffineTransform(translationX: rect.minX, y: rect.minY))
            var path = Path()
            path.addEllipse(in: CGRect(x: 4, y: 4, width: 14, height: 14))
            path.move(to: CGPoint(x: 20, y: 20))
            path.addLine(to: CGPoint(x: 16.4, y: 16.4))
            return path.applying(scale)
        }
    }
}
