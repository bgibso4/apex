/// A Run trend's graph, as its chart is given it: a mark a week (a bar, or a dot for pace), each already placed from
/// 0 at the foot to 1 at the top, and the 4-week average line over them, a level a week (run-decisions 26a, 28b;
/// the demo's tiles). Pain has no marks and two lines, After drawn dotted. No renderer's type is in it.
public nonisolated struct RunChart: Equatable, Sendable {
    public enum Marks: Equatable, Sendable {
        /// A bar a week, as tall as its level; a week with none has no bar.
        case bars
        /// A dot a week at its level; a week with none has no dot.
        case dots
        /// Lines only.
        case none
    }

    /// A line across the graph at a level of its scale, with its value at the right (Trends' y-axis).
    public struct Tick: Equatable, Sendable {
        /// 0 at the foot, 1 at the top.
        public let level: Double
        public let text: String
    }

    /// A month's name under the graph, centred on the week it begins in (Trends).
    public struct MonthLabel: Equatable, Sendable {
        /// The week's centre, 0 at the graph's left and 1 at its right.
        public let along: Double
        public let text: String
    }

    public let marks: Marks
    /// A level a week, oldest first; nil for a week with nothing to mark.
    public let levels: [Double?]
    /// The 4-week average lines, a level a week, with no gap: a week with none carries the one before it, and the
    /// weeks before the first carry the first. The second, Pain's After, is drawn dotted.
    public let lines: [[Double]]
    /// Trends' y-axis, bottom first; none on the tab's tiles.
    public internal(set) var ticks: [Tick] = []
    /// Trends' months; none on the tab's tiles.
    public internal(set) var months: [MonthLabel] = []
    /// The week a finger is on, Trends' drag (8a): drawn white, the rule through it.
    public internal(set) var picked: Int?

    /// `values` a week placed by `level` (0 at the foot, 1 at the top, kept inside), with `averages` the 4-week
    /// average lines over the same weeks.
    init(marks: Marks, values: [Double?], averages: [[Double?]], level: (Double) -> Double) {
        func placed(_ value: Double) -> Double { min(max(level(value), 0), 1) }
        self.marks = marks
        levels = marks == .none ? [] : values.map { $0.map(placed) }
        lines = averages.map { line in
            let first = line.compactMap(\.self).first.map(placed) ?? 0
            var last: Double?
            return line.map { value in
                let shown = value.map(placed) ?? last ?? first
                last = shown
                return shown
            }
        }
    }
}
