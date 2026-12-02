import Core
import Training

/// A week of training as Progress counts it, or a month's mean of such weeks: sets logged, workouts, minutes and
/// Avg RPE (plan 2026-12-02-progress, rules 16 to 18).
nonisolated struct TrainingWeek: Equatable, Sendable {
    /// Its first day.
    let first: Day
    let kind: WeeklyBars.Kind
    let sets: Double
    let sessions: Double
    let minutes: Double
    /// The mean of its workouts' Avg RPE (`WorkoutSummary`). Nil when none was rated.
    let rpe: Double?

    /// A week from `first` holding `entries`.
    private init(first: Day, kind: WeeklyBars.Kind, entries: [HistoryEntry]) {
        self.first = first
        self.kind = kind
        sets = Double(entries.map(\.summary.setsLogged).reduce(0, +))
        sessions = Double(entries.count)
        minutes = Double(entries.map(\.summary.minutes).reduce(0, +))
        rpe = Self.mean(entries.compactMap(\.summary.averageRPE))
    }

    /// The mean of `weeks`, as the slot from `first` of `kind`. Nil with none.
    private init?(meanOf weeks: [Self], first: Day, kind: WeeklyBars.Kind) {
        guard let sets = Self.mean(weeks.map(\.sets)), let sessions = Self.mean(weeks.map(\.sessions)),
            let minutes = Self.mean(weeks.map(\.minutes))
        else { return nil }
        self.first = first
        self.kind = kind
        self.sets = sets
        self.sessions = sessions
        self.minutes = minutes
        rpe = Self.mean(weeks.compactMap(\.rpe))
    }

    private static func mean(_ values: [Double]) -> Double? {
        values.isEmpty ? nil : values.reduce(0, +) / Double(values.count)
    }

    /// The mean of the training weeks among `weeks`: the big number and the dashed line (turn 19: "averages over
    /// training weeks only (no deloads, gaps or this week)"). Nil with none.
    static func average(of weeks: [Self]) -> Self? {
        weeks.first.flatMap { Self(meanOf: weeks.filter { $0.kind == .training }, first: $0.first, kind: .training) }
    }

    /// Every calendar week `days` touches, whole, each from the weekday `history`'s weeks open on.
    static func calendar(over days: ClosedRange<Day>, in history: ProgressHistory) -> [Self] {
        let opens = days.lowerBound.adding(days: -history.weekOpens.days(until: days.lowerBound.weekday))
        return stride(from: 0, through: days.upperBound.days(since: opens), by: 7).map { offset in
            let first = opens.adding(days: offset)
            let week = first...first.adding(days: 6)
            let entries = history.entries(in: week)
            let kind: WeeklyBars.Kind =
                week.contains(history.today)
                ? .underWay
                : entries.isEmpty ? .empty : entries.allSatisfy(\.isDeload) ? .deload : .training
            return Self(first: first, kind: kind, entries: entries)
        }
    }

    /// A week for each week of `run`'s program, its workouts by the week they were of; for the run the app is on,
    /// the week it is in under way and those after it ahead; for one that ended, the weeks up to its last day.
    static func ofProgram(_ run: ProgressRun, in history: ProgressHistory) -> [Self] {
        let progress = run.progress
        let entries = history.entries(of: run)
        let isOn = run.endedOn == nil
        let hasBegun = progress.today >= progress.run.startedOn
        let weeks = progress.program.blocks.flatMap(\.weeks)
        return weeks.enumerated().compactMap { index, week in
            let number = index + 1
            let done = entries.filter { $0.record.week == number }
            let opens = progress.run.firstDay(ofWeek: number, of: progress.program)
            // A run that ended early has the weeks it reached, and any it did a workout of. The day it ended is
            // the day the next may start, so a week that only opens that day was not reached.
            if !isOn, number > 1, done.isEmpty, opens.map({ $0 >= run.lastDay }) ?? true { return nil }
            let isAhead = isOn && (progress.week.map { number > $0 } ?? !hasBegun)
            let kind: WeeklyBars.Kind =
                isOn && progress.week == number
                ? .underWay
                : isAhead ? .ahead : done.isEmpty ? .empty : week.isDeload ? .deload : .training
            return Self(first: opens ?? progress.run.startedOn, kind: kind, entries: done)
        }
    }

    /// `weeks` as `bucket`'s slots, counted from the first week's: each the mean of its training weeks, the one
    /// under way outlined with what it has so far, one with no training week empty (21b). A week is its own slot.
    static func slots(of weeks: [Self], by bucket: ProgressBucket) -> [Self] {
        guard let origin = weeks.first?.first, bucket != .week else { return weeks }
        let grouped = Dictionary(grouping: weeks) { bucket.slot(of: $0.first, from: origin) ?? 0 }
        return (0...(grouped.keys.max() ?? 0)).map { slot in
            let held = grouped[slot] ?? []
            let first = held.first?.first ?? origin
            let underWay = held.first { $0.kind == .underWay }
            let training = held.filter { $0.kind == .training }
            if let underWay {
                return Self(meanOf: training, first: first, kind: .underWay) ?? underWay
            }
            return Self(meanOf: training, first: first, kind: .training)
                ?? Self(first: first, kind: .empty, entries: [])
        }
    }
}
