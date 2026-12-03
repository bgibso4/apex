import Core

/// A main lift's est. 1RM over a period, as Exercise detail's graph draws it (exercise-detail-notes, "Main-lift
/// graph"; APEX README, "Est. 1RM graph"; plan 2026-12-02-exercise-detail, PR 2): the smoothed line, the best-so-far
/// staircase and its PRs, the labelled scale, the months, and the program strip. Values only: every place is from 0
/// to 1, along the period and up the scale, and no renderer's type is in it.
public nonisolated struct TrendSeries: Equatable, Sendable {
    public struct Session: Equatable, Sendable {
        /// From 0 at the period's first day to 1 at its last.
        public let along: Double
        /// Its est. 1RM in pounds (`LiftSessions`').
        public let estimatedMax: Double
        /// Where the line passes it: `TrendLine`'s smoothing.
        public let line: Double
        /// The best so far once it was done, what came before the period included.
        public let best: Double
        /// It raised the best: a PR, a moss dot.
        public let isRecord: Bool
        let day: Day
        /// "335 × 3".
        let topSet: String?
    }

    /// A corner of the best-so-far staircase: from `along` the best is `pounds`.
    public struct Step: Equatable, Sendable {
        public let along: Double
        public let pounds: Double

        package init(along: Double, pounds: Double) {
            self.along = along
            self.pounds = pounds
        }
    }

    /// A label under the strip: a month at its first day, or the period's first and last day when under two
    /// months show.
    public struct MonthLabel: Equatable, Sendable {
        public let along: Double
        public let text: String
        public let anchor: LabelAnchor
    }

    /// Where a label under the strip is held to its place.
    public enum LabelAnchor: Sendable { case leading, center, trailing }

    /// The sessions in the period with an est. 1RM, the oldest first.
    public let sessions: [Session]
    /// The best before the period; nil with nothing before it.
    public let bestBefore: Double?
    /// The three labelled lines: low, middle, high, in pounds, at round values of the shown unit.
    public let scale: [Double]
    /// Its numbers are shown through it: the Weight setting.
    let measures: Measures
    public let months: [MonthLabel]
    public let strip: TrendStrip

    /// The steps a scale may take, in the shown unit: the smallest that leaves the most under the top line is taken.
    /// The Weight graph's scale takes the same (`WeightSeries`).
    static let steps: [Double] = [5, 10, 20, 25, 40, 50, 100, 200]
    /// The low line is the least rounded down to this.
    private static let floor: Double = 10
    /// Past this many months, every other month is labelled; past twice it, the quarters, January with its year
    /// (the demo's All).
    private static let monthsLabelled = 7

    /// `sessions` of one exercise, the newest first (`ExerciseDetailPage`'s); `runs` the newest first; its numbers
    /// and its scale in `measures`' unit.
    package init(
        of sessions: [ExerciseSession], runs: [ProgressRun], over days: ClosedRange<Day>, measures: Measures
    ) {
        let scored = sessions.reversed().compactMap { session in
            session.estimatedMax.map { (session: session, pounds: $0) }
        }
        let before = scored.filter { $0.session.day < days.lowerBound }.map(\.pounds).max()
        let inside = scored.filter { days.contains($0.session.day) }
        let length = days.upperBound.days(since: days.lowerBound)
        let lines = TrendLine.smoothed(inside.map(\.pounds))
        var best = before
        var placed: [Session] = []
        for (index, (session, pounds)) in inside.enumerated() {
            let isRecord = best.map { pounds > $0 } ?? false
            best = max(best ?? pounds, pounds)
            placed.append(
                Session(
                    along: length == 0 ? 0.5 : Double(session.day.days(since: days.lowerBound)) / Double(length),
                    estimatedMax: pounds,
                    line: lines[index],
                    best: best ?? pounds,
                    isRecord: isRecord,
                    day: session.day,
                    topSet: session.topSet))
        }
        self.sessions = placed
        bestBefore = before
        self.measures = measures
        scale = Self.scale(
            covering: placed.flatMap { [$0.line, $0.best] } + [before].compactMap(\.self), in: measures)
        months = Self.months(over: days)
        strip = TrendStrip(runs: runs, over: days)
    }

    /// A range with a PR draws its best solid and the PR in the legend; without, dashed and "No PR in this range".
    public var hasRecord: Bool { sessions.contains(where: \.isRecord) }

    /// The staircase: the best entering the period (or the first session's, with nothing before it), each PR, and
    /// the last best held to the period's end.
    public var steps: [Step] {
        guard let first = sessions.first else { return [] }
        let start = bestBefore.map { Step(along: 0, pounds: $0) } ?? Step(along: first.along, pounds: first.best)
        let records = sessions.filter(\.isRecord).map { Step(along: $0.along, pounds: $0.best) }
        let corners = [start] + records
        guard let last = corners.last, last.along < 1 else { return corners }
        return corners + [Step(along: 1, pounds: last.pounds)]
    }

    /// While the line joins the sessions as they are, each has a dot (the demo's Program chip draws them; its 6M
    /// does not).
    public var marksSessions: Bool { sessions.count < TrendLine.smoothingThreshold }

    /// `pounds` from 0 at the low line to 1 at the high.
    public func level(_ pounds: Double) -> Double { Self.level(pounds, on: scale) }

    /// `pounds` from 0 at the low line of `scale` to 1 at its high; the middle with no lines to place it between.
    static func level(_ pounds: Double, on scale: [Double]) -> Double {
        guard let low = scale.first, let high = scale.last, high > low else { return 0.5 }
        return (pounds - low) / (high - low)
    }

    /// "340", "154": a scale line's label, to the whole pound or kilogram.
    public func label(ofLine pounds: Double) -> String { measures.wholeWeight(pounds) }

    /// Low, middle and high at round values of the shown unit, in pounds: the low the least rounded down to 10, then
    /// the smallest step whose two reach past the most.
    private static func scale(covering values: [Double], in measures: Measures) -> [Double] {
        let shown = values.map(measures.weightValue)
        guard let least = shown.min(), let most = shown.max() else { return [] }
        let low = (least / floor).rounded(.down) * floor
        let step = steps.first { low + 2 * $0 > most } ?? (most - low)
        return [low, low + step, low + 2 * step].map(measures.pounds(ofWeight:))
    }

    /// The labels under the strip over `days`: the Weight graph's too (`WeightSeries`).
    static func months(over days: ClosedRange<Day>) -> [MonthLabel] {
        let length = Double(max(days.upperBound.days(since: days.lowerBound), 1))
        var month = Month(containing: days.lowerBound)
        if month.first < days.lowerBound { month = month.adding(months: 1) }
        var firsts: [Day] = []
        while month.first <= days.upperBound {
            firsts.append(month.first)
            month = month.adding(months: 1)
        }
        guard firsts.count >= 2 else {
            return [
                MonthLabel(along: 0, text: days.lowerBound.monthAndDay, anchor: .leading),
                MonthLabel(along: 1, text: days.upperBound.monthAndDay, anchor: .trailing),
            ]
        }
        let quarters = firsts.count > 2 * monthsLabelled
        let shown =
            if quarters {
                firsts.filter { Month(containing: $0).number % 3 == 1 }
            } else if firsts.count > monthsLabelled {
                firsts.enumerated().filter { $0.offset.isMultiple(of: 2) }.map(\.element)
            } else {
                firsts
            }
        return shown.map { first in
            let isJanuary = quarters && Month(containing: first).number == 1
            return MonthLabel(
                along: Double(first.days(since: days.lowerBound)) / length,
                text: isJanuary ? first.monthAndYear : first.shortMonth,
                anchor: .center)
        }
    }
}
