import SwiftUI

/// The filter button's glyph: two sliders, as every demo draws it and the README names it (`filter`, "two sliders":
/// design/README.md, "Reaching a state"). One drawing for History's, All exercises' and the exercise picker's filter
/// buttons. The demos' `svg` (history.dc.html, exercises.dc.html, live.dc.html, all the same): 20 px, a 24 grid,
/// `M4 7h9M17 7h3M4 17h3M11 17h9`, circles of 2.2 at (15, 7) and (9, 17), stroke 2.1, round caps. SF Symbols'
/// `slider.horizontal.3` draws three lines. Blue while a filter is on, the text's colour otherwise.
struct FilterGlyph: View {
    let isOn: Bool

    private nonisolated enum Metric {
        static let size: CGFloat = 20
        static let grid: CGFloat = 24
        static let stroke: CGFloat = 2.1
        static let knob: CGFloat = 2.2
    }

    var body: some View {
        Sliders()
            .stroke(
                isOn ? Tokens.Color.accent : Tokens.Color.text,
                style: StrokeStyle(lineWidth: Metric.stroke * Metric.size / Metric.grid, lineCap: .round)
            )
            .frame(width: Metric.size, height: Metric.size)
    }

    /// The demo's path on its 24 grid, scaled to the frame.
    private nonisolated struct Sliders: Shape {
        /// `M4 7h9M17 7h3M4 17h3M11 17h9`: each line's start and end.
        private static let lines: [(start: CGPoint, end: CGPoint)] = [
            (CGPoint(x: 4, y: 7), CGPoint(x: 13, y: 7)),
            (CGPoint(x: 17, y: 7), CGPoint(x: 20, y: 7)),
            (CGPoint(x: 4, y: 17), CGPoint(x: 7, y: 17)),
            (CGPoint(x: 11, y: 17), CGPoint(x: 20, y: 17)),
        ]
        /// The two knobs' centres.
        private static let knobs = [CGPoint(x: 15, y: 7), CGPoint(x: 9, y: 17)]

        func path(in rect: CGRect) -> Path {
            let scale = CGAffineTransform(scaleX: rect.width / Metric.grid, y: rect.height / Metric.grid)
                .concatenating(CGAffineTransform(translationX: rect.minX, y: rect.minY))
            var path = Path()
            for line in Self.lines {
                path.move(to: line.start)
                path.addLine(to: line.end)
            }
            let knobBox = CGSize(width: Metric.knob * 2, height: Metric.knob * 2)
            for knob in Self.knobs {
                path.addEllipse(
                    in: CGRect(origin: CGPoint(x: knob.x - Metric.knob, y: knob.y - Metric.knob), size: knobBox))
            }
            return path.applying(scale)
        }
    }
}
