import SwiftUI

/// The dashed average across a Training tile's chart, 0 at the foot and 1 at the top: a level that glides when it
/// changes (ported from the charts spike, docs/decisions/2026-12-02-charts).
/// Design: design/export/app/progress.dc.html (`border-top:1px dashed rgba(237,238,240,.55)`).
nonisolated struct AverageLine: Shape {
    var level: Double

    /// The demo's dash, as a browser draws a 1 px dashed border: three on, three off.
    static let dash: [CGFloat] = [3, 3]
    /// The demo's `rgba(237,238,240,.55)`: the text's white at 55%.
    static let opacity = 0.55

    var animatableData: Double {
        get { level }
        set { level = newValue }
    }

    func path(in rect: CGRect) -> Path {
        let height = rect.height * (1 - level)
        return Path { path in
            path.move(to: CGPoint(x: rect.minX, y: height))
            path.addLine(to: CGPoint(x: rect.maxX, y: height))
        }
    }
}

extension View {
    /// The dashed average over a chart, where it has one.
    func averaged(at level: Double?) -> some View {
        overlay {
            if let level {
                AverageLine(level: level)
                    .stroke(
                        Tokens.Color.text.opacity(AverageLine.opacity),
                        style: StrokeStyle(lineWidth: 1, dash: AverageLine.dash)
                    )
            }
        }
    }
}
