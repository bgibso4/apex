import SwiftUI

/// A label in capitals with a rule from it to the edge: where a program or a block starts in a list of days. A
/// program's is the main line (bold, brighter, solid rule), a block's dimmer over a dotted one (calendar-decisions,
/// "Boundary labels"; History's block label, history-decisions 2a). The demos' `gap:8px` and 1 px rules.
struct RuledLabel: View {
    let text: String
    /// The main line, a program's; else a block's.
    var isMain = false

    private enum Metric {
        static let gap: CGFloat = 8
        static let line: CGFloat = 1
        static let dot: CGFloat = 1
    }

    var body: some View {
        HStack(spacing: Metric.gap) {
            Text(text)
                .font(isMain ? Tokens.Typography.eyebrow : Tokens.Typography.blockLabel)
                .tracking(isMain ? Tokens.Typography.eyebrowTracking : Tokens.Typography.blockLabelTracking)
                .textCase(.uppercase)
                .foregroundStyle(isMain ? Tokens.Color.textSecondary : Tokens.Color.textMuted)
                .lineLimit(1)
                .fixedSize()
            Line()
                .stroke(
                    isMain ? Tokens.Color.border : Tokens.Color.borderTop,
                    style: StrokeStyle(lineWidth: Metric.line, dash: isMain ? [] : [Metric.dot, Metric.dot])
                )
                .frame(height: Metric.line)
        }
    }

    /// A line across the middle of its frame.
    private nonisolated struct Line: Shape {
        func path(in rect: CGRect) -> Path {
            Path { path in
                path.move(to: CGPoint(x: rect.minX, y: rect.midY))
                path.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
            }
        }
    }
}
