import SwiftUI

/// A lift's planned weight across a program, as a line that steps week by week. In a run a dot marks the week it
/// is in; a preview has no "this week" and no dot. Design: APEX README, Program overview ("a step line of the
/// planned weight across the program") and Program preview ("the step line with no dot"). The sizes, the stroke
/// and the dot are the two demos' (design/export/app/preview.dc.html, program.dc.html).
struct StepLine: View {
    /// One per week: how high the week sits, from 0 (the foot) to 1 (the top). Nil for a week with nothing to draw.
    let steps: [Double?]
    /// The week the dot marks, from 0. Nil for a line with no dot.
    var current: Int?

    private enum Metric {
        /// The preview demo draws its line 96 wide; the overview demo, whose line carries the dot, 120.
        static let width: CGFloat = 96
        static let widthWithDot: CGFloat = 120
        static let height: CGFloat = 26
        static let lineWidth: CGFloat = 1.5
        static let dotDiameter: CGFloat = 7
    }

    var body: some View {
        let size = CGSize(width: current == nil ? Metric.width : Metric.widthWithDot, height: Metric.height)
        let line = Steps(levels: steps)
        line
            .stroke(Tokens.Color.textSecondary, lineWidth: Metric.lineWidth)
            .overlay {
                if let current, let dot = line.middle(ofWeek: current, in: CGRect(origin: .zero, size: size)) {
                    Circle()
                        .fill(Tokens.Color.accent)
                        .frame(width: Metric.dotDiameter, height: Metric.dotDiameter)
                        .position(dot)
                }
            }
            .frame(width: size.width, height: size.height)
    }
}

/// The line itself: a flat run per week, the riser to the next week's height at the week's start.
private nonisolated struct Steps: Shape {
    let levels: [Double?]

    /// The line keeps this far from the top and the foot of its frame.
    private static let inset: CGFloat = 3

    func path(in rect: CGRect) -> Path {
        var path = Path()
        var isDrawing = false
        for week in levels.indices {
            guard let run = run(ofWeek: week, in: rect) else {
                isDrawing = false
                continue
            }
            if isDrawing {
                path.addLine(to: run.start)
            } else {
                path.move(to: run.start)
            }
            path.addLine(to: run.end)
            isDrawing = true
        }
        return path
    }

    /// The middle of a week's flat run: where its dot sits. Nil for a week with nothing to draw.
    func middle(ofWeek week: Int, in rect: CGRect) -> CGPoint? {
        run(ofWeek: week, in: rect).map { CGPoint(x: ($0.start.x + $0.end.x) / 2, y: $0.start.y) }
    }

    /// The two ends of a week's flat run. Nil for a week that is not there, or has nothing to draw.
    private func run(ofWeek week: Int, in rect: CGRect) -> (start: CGPoint, end: CGPoint)? {
        guard levels.indices.contains(week), let level = levels[week] else { return nil }
        let weekWidth = rect.width / CGFloat(levels.count)
        let start = rect.minX + CGFloat(week) * weekWidth
        let height = rect.maxY - Self.inset - CGFloat(level) * (rect.height - 2 * Self.inset)
        return (CGPoint(x: start, y: height), CGPoint(x: start + weekWidth, y: height))
    }
}
