import SwiftUI

/// A lift's planned weight across a program, as a line that steps week by week. No dot: the preview has no
/// "this week". Design: APEX README, Program overview ("a step line of the planned weight across the program") and
/// Program preview ("the step line with no dot"). The size and the stroke are the preview demo's
/// (design/export/app/preview.dc.html).
struct StepLine: View {
    /// One per week: how high the week sits, from 0 (the foot) to 1 (the top). Nil for a week with nothing to draw.
    let steps: [Double?]

    private enum Metric {
        static let size = CGSize(width: 96, height: 26)
        static let lineWidth: CGFloat = 1.5
    }

    var body: some View {
        Steps(levels: steps)
            .stroke(Tokens.Color.textSecondary, lineWidth: Metric.lineWidth)
            .frame(width: Metric.size.width, height: Metric.size.height)
    }
}

/// The line itself: a flat run per week, the riser to the next week's height at the week's start.
private nonisolated struct Steps: Shape {
    let levels: [Double?]

    /// The line keeps this far from the top and the foot of its frame.
    private static let inset: CGFloat = 3

    func path(in rect: CGRect) -> Path {
        var path = Path()
        guard !levels.isEmpty else { return path }
        let weekWidth = rect.width / CGFloat(levels.count)
        var isDrawing = false
        for (week, level) in levels.enumerated() {
            guard let level else {
                isDrawing = false
                continue
            }
            let start = rect.minX + CGFloat(week) * weekWidth
            let height = rect.maxY - Self.inset - CGFloat(level) * (rect.height - 2 * Self.inset)
            if isDrawing {
                path.addLine(to: CGPoint(x: start, y: height))
            } else {
                path.move(to: CGPoint(x: start, y: height))
            }
            path.addLine(to: CGPoint(x: start + weekWidth, y: height))
            isDrawing = true
        }
        return path
    }
}
