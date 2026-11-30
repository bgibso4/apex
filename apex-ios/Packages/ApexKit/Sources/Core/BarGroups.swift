/// A row of bars in groups, with a name under each group: where each bar and each name goes. Every bar has one
/// width, so a group is exactly as wide as its share of the bars, and a name never sets a width.
/// Decided by Ben on 2026-11-30 (design/README.md): a one-week block is one bar wide, whatever it is called.
public struct BarGroups {
    /// A stretch of the row, measured from its leading edge.
    public struct Span: Equatable, Sendable {
        public let leading: Double
        public let width: Double

        public init(leading: Double, width: Double) {
            self.leading = leading
            self.width = width
        }
    }

    /// Every bar, in order.
    public let bars: [Span]
    /// Every group, from its first bar's leading edge to its last bar's trailing edge.
    public let groups: [Span]

    private let width: Double
    private let groupGap: Double

    /// - Parameters:
    ///   - counts: the bars in each group.
    ///   - width: the row's width.
    ///   - barGap: the gap between two bars of a group.
    ///   - groupGap: the gap between two groups, and the least gap between two names.
    public init(counts: [Int], width: Double, barGap: Double, groupGap: Double) {
        let barCount = counts.reduce(0, +)
        let gaps = barGap * Double(barCount - counts.count) + groupGap * Double(counts.count - 1)
        let barWidth = barCount > 0 ? max(width - gaps, 0) / Double(barCount) : 0

        var bars: [Span] = []
        var groups: [Span] = []
        var leading = 0.0
        for count in counts {
            let groupLeading = leading
            for _ in 0..<count {
                bars.append(Span(leading: leading, width: barWidth))
                leading += barWidth + barGap
            }
            groups.append(Span(leading: groupLeading, width: max(leading - barGap - groupLeading, 0)))
            leading += groupGap - barGap
        }
        self.bars = bars
        self.groups = groups
        self.width = width
        self.groupGap = groupGap
    }

    /// Where each group's name goes, given how wide each would be on its own: one value per group.
    ///
    /// A name has room up to where the next name starts, less the gap between groups; the last has room up to the
    /// row's end. It starts under its group's first bar when it fits in its room from there. Otherwise it ends where
    /// its room ends and starts earlier, under the bars before it. One that does not fit even from the row's leading
    /// edge is cut to its room. So names keep their order, never overlap, and it is the earlier of two that is cut.
    public func names(widths: [Double]) -> [Span] {
        var names: [Span] = []
        var room = width
        for (group, nameWidth) in zip(groups, widths).reversed() {
            // The width first, so a name that moves is offered exactly its own width, not a sum that is a hair off.
            let shown = max(min(nameWidth, room), 0)
            let leading = max(min(group.leading, room - shown), 0)
            names.append(Span(leading: leading, width: shown))
            room = leading - groupGap
        }
        return names.reversed()
    }
}
