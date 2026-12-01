/// A row of bars in groups, with a name under each group: where each bar goes, and which form of each group's name
/// is drawn. Every bar has one width, so a group is exactly as wide as its share of the bars, and a name never sets
/// a width. Decided by Ben on 2026-11-30 (design/README.md): a one-week block is one bar wide, whatever it is
/// called, and its name is under its own bars or not drawn.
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

    /// - Parameters:
    ///   - counts: the bars in each group.
    ///   - width: the row's width.
    ///   - barGap: the gap between two bars of a group.
    ///   - groupGap: the gap between two groups.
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
    }

    /// Which form of each group's name is drawn under it, given how wide each form would be on its own, in the
    /// order they are preferred (a block's full name, then its short form when it has one). One value per group:
    /// the form's place among the widths given for its group, or nil for a group whose name is not drawn.
    ///
    /// A name starts under its group's first bar and its room is the group's own width: the first form no wider
    /// than that is drawn, whole. So a name never reaches past its group, never sits under another group's bars
    /// and is never cut; one with no form that fits is left out.
    public func names(widths: [[Double]]) -> [Int?] {
        zip(groups, widths).map { group, forms in forms.firstIndex { $0 <= group.width } }
    }
}
