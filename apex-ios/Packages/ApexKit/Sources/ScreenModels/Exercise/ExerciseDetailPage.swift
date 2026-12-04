import Core
import Training

/// Exercise detail on one period of one chip (exercise-detail-notes; plan 2026-12-02-exercise-detail, "Data"): the
/// card's numbers for the period; the rep records and the sessions, which are the exercise's whole history.
public nonisolated struct ExerciseDetailPage: Equatable, Sendable {
    /// The dates between the arrows, or on Program the program's name.
    public let label: String
    public let canGoBack: Bool
    public let canGoForward: Bool
    /// "368": Progress's tile's number, the mean of the best three sessions' est. 1RMs in the period; "–" with none
    /// there. On the page holding today, Ben's stated number while it is his (`StatedMax`).
    public let now: String
    /// "lb", "kg": the unit of Now, Best and the readouts.
    public let unit: String
    /// The Weight setting the page was read with: Set est. 1RM and Edit exercise are typed and written in it.
    let measures: Measures
    /// "Now", or "Now · set by hand" while `now` is his stated number (e3c).
    public var nowLabel: String { isStated ? "Now · set by hand" : "Now" }
    /// `now` is his stated number.
    let isStated: Bool
    /// The sets' own Now, unrounded: Set est. 1RM's line and its first number. Nil with none.
    let setsNow: Double?
    /// "370 · Oct 15", "168 · Oct 15" in kilograms: the best session's est. 1RM on or before the period's last day, and
    /// its day (rule 4).
    public let best: String?
    /// The corner's change against the period's baseline (Progress's rule). Nil with nothing to compare.
    public let change: PercentChange?
    public let records: RepRecords
    /// Every session of it, the newest first.
    public let sessions: [ExerciseSession]
    /// Its graph is est. 1RM, its sessions' number est. 1RM; else Weight and RPE (rule 3).
    public let isMainLift: Bool
    /// A main lift's est. 1RM graph over the period; nil for an accessory.
    public let trend: TrendSeries?
    /// An accessory's Weight graph over the period; nil for a main lift.
    public let weight: WeightSeries?

    /// The Sessions page's month cards: "November 2026" and its sessions, the newest first (turn 21: "month
    /// cards").
    public struct SessionMonth: Equatable, Sendable, Identifiable {
        public let title: String
        public let sessions: [ExerciseSession]
        public var id: String { title }
    }

    /// Every session by month, the newest first.
    public var months: [SessionMonth] {
        var months: [(month: Month, sessions: [ExerciseSession])] = []
        for session in sessions {
            let month = Month(containing: session.day)
            if months.last?.month == month {
                months[months.count - 1].sessions.append(session)
            } else {
                months.append((month, [session]))
            }
        }
        return months.map { SessionMonth(title: $0.month.title, sessions: $0.sessions) }
    }

    /// Page `index` of `chip` for `exercise`, 0 the latest; an index past the last page is the last.
    init(
        of exercise: Exercise,
        isMainLift: Bool,
        stated: StatedMax?,
        in history: ProgressHistory,
        chip: ProgressChip,
        index: Int
    ) {
        let page = ProgressPeriod.Page(index, of: chip, in: history)
        label = page.period.label
        canGoBack = page.canGoBack
        canGoForward = page.canGoForward
        self.isMainLift = isMainLift
        let measures = history.measures
        self.measures = measures
        unit = measures.weightUnit
        sessions = history.entries.compactMap { ExerciseSession(of: exercise.id, in: $0, measures: measures) }
        records = RepRecords(of: sessions, today: history.today, measures: measures)
        let days = page.period.days
        trend = isMainLift ? TrendSeries(of: sessions, runs: history.runs, over: days, measures: measures) : nil
        weight = isMainLift ? nil : WeightSeries(of: sessions, runs: history.runs, over: days, measures: measures)
        // Now and the change are Progress's tile's for the lift: never worked out twice.
        let tile = LiftTile.tile(of: exercise, on: chip, over: page.period, in: history)
        change = tile.tile.change
        setsNow = tile.tile.pounds
        if let stated, page.period.days.contains(history.today),
            stated.isInUse(of: exercise.id, after: history.entries.flatMap(\.record.sets))
        {
            now = measures.wholeWeight(stated.pounds)
            isStated = true
        } else {
            now = tile.tile.value
            isStated = false
        }
        // The earliest of the best on a tie: the day it was first lifted.
        let best = sessions.reversed().filter { $0.day <= page.period.days.upperBound }
            .reduce(nil as ExerciseSession?) { kept, next in
                (next.estimatedMax ?? 0) > (kept?.estimatedMax ?? 0) ? next : kept
            }
        self.best = best.flatMap { session in
            session.estimatedMax.map { "\(measures.wholeWeight($0)) · \(session.day.monthAndDay)" }
        }
    }
}
