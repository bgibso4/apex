/// A Progress training tile's bars, as its chart is given them: one a week, a month or longer, each as tall as its
/// share of the track, and the dashed average (progress-decisions, Locked "Training charts"; plan
/// 2026-12-02-progress, rules 17 to 20). No renderer's type is in it.
public nonisolated struct WeeklyBars: Equatable, Sendable {
    /// What a slot of a training chart is (turn 19).
    public enum Kind: Equatable, Sendable {
        /// Counted in the average.
        case training
        /// Drawn darker, and in no average.
        case deload
        /// The week or month today is in: an outline, "so far".
        case underWay
        /// A week of the program not reached: the empty track.
        case ahead
        /// Nothing done in it.
        case empty
    }

    public struct Bar: Equatable, Sendable {
        /// From 0 to 1 of the track, true to scale from zero.
        public let height: Double
        public let kind: Kind
    }

    public let bars: [Bar]
    /// Where the dashed line sits, from 0 to 1 of the track. Nil with no training week to average.
    public let average: Double?

    /// The track's top over the tallest bar: the demo's tallest stands at about 82% of the track.
    private static let headroom = 1.2

    package init(_ values: [(value: Double, kind: Kind)], average: Double?) {
        let top = Self.headroom * (values.map(\.value) + [average ?? 0]).reduce(0, max)
        bars = values.map { Bar(height: top > 0 ? $0.value / top : 0, kind: $0.kind) }
        self.average = average.map { top > 0 ? $0 / top : 0 }
    }
}
