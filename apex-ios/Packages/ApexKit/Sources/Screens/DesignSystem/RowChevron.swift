import SwiftUI

/// The chevron at a row's right: a row that opens a page points right, one that grows open points down. One drawing
/// for every row (the demos' `svg`: program.dc.html, preview.dc.html, exercises.dc.html, exercise.dc.html, a 12 px
/// box on a 24 grid, `M9 6l6 6-6 6` or `M6 9l6 6 6-6`, stroke 2.6, round caps and joins). The stroke spans half the
/// box, so the mark is about 7 pt tall: SF Symbols' chevron fills its frame and drew twice that. Coloured by the
/// row's foreground style; a row that turns it as it opens rotates it itself.
struct RowChevron: View {
    enum Direction {
        case right, down
    }

    var direction = Direction.right

    private nonisolated enum Metric {
        static let grid: CGFloat = 24
        static let stroke: CGFloat = 2.6
    }

    var body: some View {
        Chevron()
            .stroke(
                style: StrokeStyle(
                    lineWidth: Metric.stroke * Tokens.Size.rowChevron / Metric.grid,
                    lineCap: .round,
                    lineJoin: .round
                )
            )
            .frame(width: Tokens.Size.rowChevron, height: Tokens.Size.rowChevron)
            .rotationEffect(direction == .down ? .degrees(90) : .zero)
    }

    /// `M9 6l6 6-6 6` on the demo's 24 grid, scaled to the frame.
    private nonisolated struct Chevron: Shape {
        func path(in rect: CGRect) -> Path {
            let scale = CGAffineTransform(scaleX: rect.width / Metric.grid, y: rect.height / Metric.grid)
                .concatenating(CGAffineTransform(translationX: rect.minX, y: rect.minY))
            var path = Path()
            path.move(to: CGPoint(x: 9, y: 6))
            path.addLine(to: CGPoint(x: 15, y: 12))
            path.addLine(to: CGPoint(x: 9, y: 18))
            return path.applying(scale)
        }
    }
}
