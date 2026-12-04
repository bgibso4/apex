import Core
import Foundation
import Training

/// An accessory's weight over a period, as Exercise detail's Weight card draws it (APEX README, "Accessory graph";
/// plan 2026-12-02-exercise-detail, PR 3; the Accessory demo, Hammer Curl): a step line of the weight used, a grey bar
/// of average reps per set for each session (a month, a quarter or a half-year once there are more than 45), three
/// even round lines with no labels, the months and the program strip as the est. 1RM graph has them. No PR and no
/// best. Values only: every place is from 0 to 1, along the period, up the weight's lines and up the bars.
public nonisolated struct WeightSeries: Equatable, Sendable {
    /// A grey bar: one session, or the sessions of one month, quarter or half-year.
    public struct Bar: Equatable, Sendable {
        /// From 0 at the period's first day to 1 past its last: a session's own place, both the same; a bucket's
        /// first and last place inside the period.
        public let start: Double
        public let end: Double
        /// A session's bar, drawn its fixed width at its place; else a bucket's, as wide as its months.
        public let isSession: Bool
        /// Its average reps per set, from 0 at the lowest bar's in the period to 1 at the highest's.
        public let reps: Double
        /// What the card's numbers say while it is picked.
        public let readout: TrendReadout
        /// The weight its readout says, its (last) session's: where its dot sits on the weight line.
        public let pounds: Double
        /// Its (last) session's day: the block it lights.
        let day: Day

        /// Where a finger finds it, and its rule and dot are drawn.
        public var centre: Double { (start + end) / 2 }
    }

    public let bars: [Bar]
    /// The weight line's corners: the period's first weight from its start, each change at its session, the last
    /// weight held to the end. Never averaged.
    public let steps: [TrendSeries.Step]
    /// The three unlabelled lines: low, middle, high, in pounds, at round values of the shown unit.
    public let scale: [Double]
    /// "lb", "kg": the unit of its numbers.
    public let unit: String
    public let months: [TrendSeries.MonthLabel]
    public let strip: TrendStrip
    /// The card's numbers at rest: "Latest", the last weight in the period, its block, sets and RPE.
    public let latest: TrendReadout
    /// The corner: "+2.5 lb" (or "+1.1 kg") a gain, in moss; "Same weight" and a drop in grey, as Progress's changes.
    /// Nil with no session in the period.
    public let change: PercentChange?

    /// Never more bars than this: past it a bar a month, then a quarter, then a half-year (owner 2026-11-25,
    /// Exercise turns 38a and 39a).
    static let barsAtMost = 45

    /// `sessions` of one exercise, the newest first (`ExerciseDetailPage`'s); `runs` the newest first. A session
    /// with no set of a weight and reps is left out (NEEDS BEN). Its numbers and its lines in `measures`' unit.
    package init(
        of sessions: [ExerciseSession], runs: [ProgressRun], over days: ClosedRange<Day>, measures: Measures
    ) {
        let length = Double(max(days.upperBound.days(since: days.lowerBound), 1))
        func along(_ day: Day) -> Double { min(max(Double(day.days(since: days.lowerBound)) / length, 0), 1) }
        let strip = TrendStrip(runs: runs, over: days)
        let inside = sessions.reversed().compactMap { session -> Weighed? in
            guard days.contains(session.day), let set = session.heaviestSet, !session.reps.isEmpty else { return nil }
            return Weighed(session: session, heaviest: set)
        }
        let bucket = Self.bucket(of: inside.count, over: days)
        let pieces: [Piece] =
            if let bucket {
                Self.pieces(of: inside, in: bucket, over: days, along: along)
            } else {
                inside.map { weighed in
                    let place = along(weighed.session.day)
                    return Piece(
                        start: place,
                        end: place,
                        members: [weighed],
                        last: weighed,
                        label: weighed.session.day.weekdayMonthAndDay)
                }
            }
        let averages = pieces.map(\.averageReps)
        let fewest = averages.min() ?? 0
        let most = averages.max() ?? 0
        bars = zip(pieces, averages).map { piece, average in
            Bar(
                start: piece.start,
                end: piece.end,
                isSession: bucket == nil,
                reps: most > fewest ? (average - fewest) / (most - fewest) : 1,
                readout: bucket == nil
                    ? Self.readout(of: piece.last, in: strip.readout(on: piece.last.session.day), measures)
                    : Self.readout(of: piece, measures),
                pounds: piece.last.pounds,
                day: piece.last.session.day)
        }
        steps = Self.steps(of: inside, along: along)
        scale = Self.scale(covering: inside.map(\.pounds), in: measures)
        unit = measures.weightUnit
        months = TrendSeries.months(over: days)
        self.strip = strip
        (latest, change) = Self.rest(of: inside, block: { bucket == nil ? strip.readout(on: $0) : nil }, measures)
    }

    /// The card at rest: Latest, the last weight with its block (`block` of its day: none for bars of buckets, the
    /// demo's 1Y and All) and line, and the change from the first; "–" and no change with no session.
    private static func rest(
        of inside: [Weighed], block: (Day) -> String?, _ measures: Measures
    ) -> (TrendReadout, PercentChange?) {
        guard let last = inside.last, let first = inside.first else {
            return (
                TrendReadout(label: "Latest", value: TrainingTile.none, cornerLabel: "", corner: "", context: ""), nil
            )
        }
        let rest = readout(of: last, in: block(last.session.day), measures)
        return (
            TrendReadout(label: "Latest", value: rest.value, cornerLabel: "", corner: "", context: rest.context),
            change(from: first.pounds, to: last.pounds, in: measures)
        )
    }

    /// `pounds` from 0 at the low line to 1 at the high.
    public func level(_ pounds: Double) -> Double { TrendSeries.level(pounds, on: scale) }

    /// The bar a finger at `finger` across a plot `width` wide picks: the nearest, with no snap. Nil with none.
    public func pick(at finger: Double, width: Double) -> Int? {
        let finger = min(max(finger, 0), width)
        return bars.indices.min { abs(bars[$0].centre * width - finger) < abs(bars[$1].centre * width - finger) }
    }

    /// The strip's segment a picked bar lights, and the column over the plot.
    public func segment(of bar: Int) -> Int? { strip.segment(on: bars[bar].day) }

    /// A session with the weight it was done at: its heaviest set's, with its kilograms as typed.
    private struct Weighed: Equatable {
        let session: ExerciseSession
        let heaviest: SetValues

        var pounds: Double { heaviest.pounds ?? 0 }
    }

    /// A bar before it is scaled: its place, its sessions (the oldest first), and its readout's label.
    private struct Piece {
        let start: Double
        let end: Double
        let members: [Weighed]
        let last: Weighed
        let label: String

        /// Reps per set over its sets of reps.
        var averageReps: Double {
            let reps = members.flatMap(\.session.reps)
            return Double(reps.reduce(0, +)) / Double(max(reps.count, 1))
        }
    }

    /// Nil for a bar a session; past 45 sessions the smallest of month, quarter and half-year that keeps the bars to
    /// 45, the steps of Progress's weekly charts (`ProgressBucket`).
    private static func bucket(of sessions: Int, over days: ClosedRange<Day>) -> ProgressBucket? {
        guard sessions > barsAtMost else { return nil }
        let months = Month(containing: days.upperBound).months(since: Month(containing: days.lowerBound)) + 1
        return [ProgressBucket.month, .quarter].first { bucket in
            guard let size = bucket.months else { return false }
            return (months + size - 1) / size <= barsAtMost
        } ?? .halfYear
    }

    private static func pieces(
        of inside: [Weighed], in bucket: ProgressBucket, over days: ClosedRange<Day>, along: (Day) -> Double
    ) -> [Piece] {
        guard let size = bucket.months else { return [] }
        var slots: [(slot: Int, members: [Weighed])] = []
        for weighed in inside {
            guard let slot = bucket.slot(of: weighed.session.day, from: days.lowerBound) else { continue }
            if slots.last?.slot == slot {
                slots[slots.count - 1].members.append(weighed)
            } else {
                slots.append((slot, [weighed]))
            }
        }
        return slots.compactMap { slot, members in
            guard let last = members.last else { return nil }
            let first = Month(containing: days.lowerBound).adding(months: slot * size)
            let next = first.adding(months: size)
            return Piece(
                start: along(max(first.first, days.lowerBound)),
                end: along(next.first),
                members: members,
                last: last,
                label: label(from: first, to: next.adding(months: -1)))
        }
    }

    /// "Nov 2025"; "Oct – Dec 2025"; "Nov 2025 – Jan 2026" across two years (NEEDS BEN: the demo has months only).
    private static func label(from first: Month, to last: Month) -> String {
        if first == last { return first.shortTitle }
        if first.first.year == last.first.year { return "\(first.first.shortMonth) – \(last.shortTitle)" }
        return "\(first.shortTitle) – \(last.shortTitle)"
    }

    /// A session's: "Wed, Oct 28" over "35", and "Pillars 2 · Hypertrophy · 12, 12, 11 · RPE 8": its program ·
    /// block (`block`, the strip's), else its program alone.
    private static func readout(of weighed: Weighed, in block: String?, _ measures: Measures) -> TrendReadout {
        let session = weighed.session
        let context = [block ?? session.program, session.repsLine(), session.rpeText]
        return TrendReadout(
            label: session.day.weekdayMonthAndDay,
            value: measures.weight(weighed.pounds, typed: weighed.heaviest.kilograms),
            cornerLabel: "",
            corner: "",
            context: context.compactMap(\.self).joined(separator: " · "))
    }

    /// A bucket's: "Nov 2025" over its last session's weight, never averaged, and "Pillars · 2 sessions · avg 10.8
    /// reps · avg RPE 8.5", the program its last session's (NEEDS BEN).
    private static func readout(of piece: Piece, _ measures: Measures) -> TrendReadout {
        let count = piece.members.count
        let ratings = piece.members.compactMap(\.session.rpe)
        let rating = ratings.isEmpty ? nil : Double(ratings.reduce(0, +)) / Double(ratings.count)
        let context = [
            piece.last.session.program,
            count == 1 ? "1 session" : "\(count) sessions",
            "avg \(tenths(piece.averageReps)) reps",
            rating.map { "avg RPE \(tenths($0))" },
        ]
        return TrendReadout(
            label: piece.label,
            value: measures.weight(piece.last.pounds, typed: piece.last.heaviest.kilograms),
            cornerLabel: "",
            corner: "",
            context: context.compactMap(\.self).joined(separator: " · "))
    }

    private static func tenths(_ value: Double) -> String {
        value.formatted(.number.locale(.english).grouping(.never).precision(.fractionLength(1)))
    }

    private static func steps(of inside: [Weighed], along: (Day) -> Double) -> [TrendSeries.Step] {
        guard let first = inside.first else { return [] }
        var corners = [TrendSeries.Step(along: 0, pounds: first.pounds)]
        for weighed in inside.dropFirst() where weighed.pounds != corners[corners.count - 1].pounds {
            corners.append(TrendSeries.Step(along: along(weighed.session.day), pounds: weighed.pounds))
        }
        let last = corners[corners.count - 1]
        return last.along < 1 ? corners + [TrendSeries.Step(along: 1, pounds: last.pounds)] : corners
    }

    /// Three even lines at round weights of the shown unit, in pounds, around the period's middle: the smallest of the
    /// est. 1RM graph's steps whose lines hold every weight, the middle line the middle weight rounded to it (the
    /// demo's 30, 35, 40 for 32.5 to 35; 25, 30, 35 for 25 to 35).
    private static func scale(covering values: [Double], in measures: Measures) -> [Double] {
        let shown = values.map(measures.weightValue)
        guard let least = shown.min(), let most = shown.max() else { return [] }
        let middle = (least + most) / 2
        let lines =
            TrendSeries.steps.lazy.compactMap { step -> [Double]? in
                let centre = max((middle / step).rounded() * step, step)
                return centre - step <= least && most <= centre + step ? [centre - step, centre, centre + step] : nil
            }
            .first ?? [least, middle, most]
        return lines.map(measures.pounds(ofWeight:))
    }

    private static func change(from first: Double, to last: Double, in measures: Measures) -> PercentChange {
        let difference = last - first
        if difference == 0 { return PercentChange(text: "Same weight", isGain: false) }
        let sign = difference > 0 ? "+" : "−"
        return PercentChange(text: "\(sign)\(measures.weightWithUnit(abs(difference)))", isGain: difference > 0)
    }
}
