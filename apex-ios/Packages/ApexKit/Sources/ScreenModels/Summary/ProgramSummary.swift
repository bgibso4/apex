import Core
import Training

/// The Program summary, the calm report of a run (design/export/app/summary.dc.html and summaryEnded.dc.html;
/// summary-decisions, the Locked table; plan 2026-12-02-program-summary). Every number comes from a home that
/// already holds it: the run's tallies (`RunProgress`), Home's celebration card's stats (`ProgramComplete`), and
/// each workout as History knows it (`HistoryEntry`: its `WorkoutSummary`, its sets).
public nonisolated struct ProgramSummary: Equatable, Sendable {
    /// The top card (2a): sessions done of those planned as the hero, the phase bar, Adherence · PRs · Best streak.
    public struct Top: Equatable, Sendable {
        /// "Aug 3 – Oct 18": the run's first day to the last it counts (`ProgramSummary.lastDay(of:endedOn:)`).
        public let range: String
        /// Ended before its last planned day (`ProgramSummary.lastDay(of:endedOn:)`).
        public let endedEarly: Bool
        public let done: Int
        /// Every session the run plans: the hero's "/ 55".
        public let planned: Int
        /// Each week's bar filled by its share done, as Home's celebration card and ended card fill theirs.
        public let blocks: [ProgramCard.Block]
        public let stats: [SummaryStat]

        /// At the card's right: "Aug 3 – Oct 18", or "Aug 3 – Aug 20 · Ended" for a run ended before its last day.
        public var dates: String { range + (endedEarly ? " · Ended" : "") }
    }

    /// A row of a card of label and value: "Sets", "612" in the text's ink, " of 651 as prescribed" in grey.
    public struct Line: Equatable, Sendable, Identifiable {
        public let label: String
        /// The part in the text's ink. Nil for a value all in grey ("Friday · 2 of the 3").
        public let strong: String?
        public let rest: String

        public var id: String { label }

        package init(label: String, strong: String?, rest: String) {
            self.label = label
            self.strong = strong
            self.rest = rest
        }
    }

    public let top: Top
    /// Only the program's main lifts trained in the run, sorted by change, the largest gain first.
    public let mainLifts: [LiftChange]
    /// Every est. 1RM the run raised, then its rep records (15b).
    public let records: RunRecords
    /// Pre-workout, then Post-workout: the program's protocols, each done of the workouts that held it (15b).
    public let protocols: [ProtocolGroup]
    /// Sets, Avg RPE, Training time, Missed and, when a weekday was missed more than once, Most missed (turn 5).
    public let adherence: [Line]
    /// Cardio: Runs, Time and Longest, of every run dated from the run's first day to its last (NEEDS BEN 7), folded
    /// or not (Program Summary Demo `:26`). Empty with none: the section is hidden (NEEDS BEN 6).
    public let cardio: [Line]
    /// The run's working sets by group, then by muscle under each (15d).
    public let bodyParts: [BodyPartRow]
    /// The weekday missed most, when one was missed more than once: Most missed's day, and the Program review's
    /// "mostly Fridays". Nil when none was.
    public let mostMissedDay: Weekday?
    /// The longest run of sessions done one after another: the Program review's Best streak (NEEDS BEN 2 of its
    /// plan; this page's Best streak counts weeks).
    public let bestSessionStreak: Int
    /// The weeks from the run's first day to its last (`RunProgress.weeks(endingOn:)`), pauses included: eleven for
    /// Pillars run straight, twelve paused a week. The Program review's first frame.
    public let weekCount: Int
    /// The top card's Adherence and Adherence's Missed, as numbers: what the Program review's You showed up says.
    public let adherencePercent: Int
    public let missedCount: Int
    /// The week of the program a run ended early stopped in: the Program review's "Ended in week 3". Nil for a run
    /// that ran to its last day, or is still on.
    public let endedInWeek: Int?

    /// The summary of the run `progress`, ended on `endedOn` (nil while it is the run the app is on), with
    /// `workouts` its finished workouts as History knows them, in any order, and `earlier` every workout before its
    /// first, of any run (what an est. 1RM rose from), its weights through `measures`.
    init(
        _ progress: RunProgress,
        endedOn: Day?,
        workouts: [HistoryEntry],
        earlier: [HistoryEntry],
        runs: [LoggedRun],
        measures: Measures
    ) {
        let program = progress.program
        let run = progress.run
        let counted = Self.lastDay(of: progress, endedOn: endedOn)
        let last = counted.day
        let oldestFirst = workouts.sorted { $0.record.startedAt < $1.record.startedAt }
        top = Top(
            range: Self.range(of: progress, to: last),
            endedEarly: counted.endedEarly,
            done: progress.workouts.count,
            planned: progress.sessionCount,
            blocks: ProgramCard(ended: progress).blocks,
            stats: ProgramComplete.stats(of: progress, endingOn: last, history: workouts)
        )
        mainLifts = Self.mainLifts(of: program, in: oldestFirst, measures)
        records = RunRecords(of: oldestFirst, earlier: earlier, measures: measures)
        protocols = ProtocolGroup.groups(of: program, in: oldestFirst)
        adherence = Self.adherence(of: progress, endingOn: last, workouts: oldestFirst)
        // A clock set back can put today, a paused run's last day, before its first: the range holds at one day.
        cardio = Self.cardio(of: runs.filter { (run.startedOn...max(run.startedOn, last)).contains($0.day) }, measures)
        bodyParts = BodyPartRow.rows(of: oldestFirst)
        mostMissedDay = Self.mostMissed(progress.missed(endingOn: last))?.day
        bestSessionStreak = progress.bestSessionStreak(endingOn: last)
        weekCount = progress.weeks(endingOn: last)
        // A finished run with none due (none planned) says 0%, as the top card does.
        adherencePercent = progress.adherencePercent(endingOn: last) ?? 0
        missedCount = progress.missed(endingOn: last).count
        // A run ended early ended inside its weeks; the guard is for a clock set back before its first day.
        endedInWeek = counted.endedEarly ? run.week(on: last, of: program) ?? 1 : nil
    }

    /// The run's last day as the summary counts it, and whether it ended early: a run ended before its last planned
    /// day ran short, and stops there; one ended on or after it ran in full, to its plan's last day. A run still on
    /// (`endedOn` nil) runs to its plan's last day, or to today with none.
    static func lastDay(of progress: RunProgress, endedOn: Day?) -> (day: Day, endedEarly: Bool) {
        let planned = progress.run.lastDay(of: progress.program)
        let endedEarly = endedOn.flatMap { ended in planned.map { ended < $0 } ?? true } ?? false
        return ((endedEarly ? endedOn : planned) ?? endedOn ?? progress.today, endedEarly)
    }

    /// "Aug 3 – Oct 18": the run's first day to `last`. Past programs' cards say it alone, with their own tag.
    static func range(of progress: RunProgress, to last: Day) -> String {
        "\(progress.run.startedOn.monthAndDay) – \(last.monthAndDay)"
    }

    // MARK: - Cardio

    /// "11 · 37.9 mi", "6 h 12 m · avg 9:49 /mi", "5.2 mi · Oct 11": a tie for longest goes to the later day.
    private static func cardio(of runs: [LoggedRun], _ measures: Measures) -> [Line] {
        guard let longest = runs.max(by: { ($0.meters, $0.day) < ($1.meters, $1.day) }) else { return [] }
        let meters = runs.map(\.meters).reduce(0, +)
        let seconds = Double(runs.map(\.seconds).reduce(0, +))
        return [
            Line(label: "Runs", strong: "\(runs.count)", rest: " · \(measures.distanceWithUnit(meters))"),
            Line(
                label: "Time",
                strong: SummaryStat.time(minutes: WholeMinutes.of(seconds)).text,
                // A run always has a distance (Ben, 2026-12-03), so a pace is always there.
                rest: measures.paceWithUnit(seconds: seconds, meters: meters).map { " · avg \($0)" } ?? ""
            ),
            Line(
                label: "Longest",
                strong: measures.distanceWithUnit(longest.meters),
                rest: " · \(longest.day.monthAndDay)"
            ),
        ]
    }

    // MARK: - Main lifts

    /// Each main lift the workouts trained: the heaviest logged set of the first workout that logged it, and of
    /// the last (NEEDS BEN 3), sorted by change. A sort that keeps the program's order between equal changes.
    private static func mainLifts(
        of program: Program, in workouts: [HistoryEntry], _ measures: Measures
    ) -> [LiftChange] {
        let changes = program.mainLifts.map(\.lift).compactMap { lift -> (LiftChange, Double)? in
            let heaviest = workouts.compactMap { entry in
                entry.record.sets.filter { $0.exerciseID == lift.id && $0.isLogged }.map(\.values)
                    .compactMap { values in values.pounds.map { (pounds: $0, kilograms: values.kilograms) } }
                    .max { $0.pounds < $1.pounds }
            }
            guard let first = heaviest.first, let last = heaviest.last else { return nil }
            let change = last.pounds - first.pounds
            return (
                LiftChange(
                    exercise: lift,
                    start: measures.load(first.pounds, typed: first.kilograms, as: lift.weight),
                    end: measures.load(last.pounds, typed: last.kilograms, as: lift.weight),
                    change: LiftChange.Change(
                        change, typed: LiftChange.typedChange(from: first.kilograms, to: last.kilograms), measures),
                    startPounds: first.pounds,
                    endPounds: last.pounds,
                    startKilograms: first.kilograms,
                    endKilograms: last.kilograms
                ),
                change
            )
        }
        return changes.enumerated()
            .sorted { lhs, rhs in
                lhs.element.1 != rhs.element.1 ? lhs.element.1 > rhs.element.1 : lhs.offset < rhs.offset
            }
            .map(\.element.0)
    }

    // MARK: - Adherence

    private static func adherence(of progress: RunProgress, endingOn last: Day, workouts: [HistoryEntry]) -> [Line] {
        let summaries = workouts.map(\.summary)
        let logged = summaries.map(\.setsLogged).reduce(0, +)
        let prescribed = summaries.map(\.setsPlanned).reduce(0, +)
        let minutes = summaries.map(\.minutes).reduce(0, +)
        let average = workouts.isEmpty ? 0 : Int((Double(minutes) / Double(workouts.count)).rounded())
        let missed = progress.missed(endingOn: last)
        var lines = [
            Line(label: "Sets", strong: "\(logged)", rest: " of \(prescribed) as prescribed"),
            averageRPE(of: workouts, in: progress.program),
            Line(
                label: "Training time",
                strong: SummaryStat.time(minutes: minutes).text,
                rest: " · avg \(SummaryStat.time(minutes: average).text)"
            ),
            Line(label: "Missed", strong: "\(missed.count)", rest: missed.count == 1 ? " session" : " sessions"),
        ]
        if let most = mostMissed(missed) {
            let rest = "\(most.day.name) · \(most.count) of the \(missed.count)"
            lines.append(Line(label: "Most missed", strong: nil, rest: rest))
        }
        return lines
    }

    /// "7.9 · 7.2 → 8.6 across blocks": the mean of the workouts' average RPEs, then the first block's → the last
    /// block's, of the blocks with a rating. "—" with none rated, as Workout complete says it.
    private static func averageRPE(of workouts: [HistoryEntry], in program: Program) -> Line {
        guard let average = workouts.averageRPE else {
            return Line(label: "Avg RPE", strong: RunProgress.undated, rest: "")
        }
        let byBlock = Dictionary(grouping: workouts) {
            $0.record.place.flatMap { program.blockIndex(ofWeek: $0.week) } ?? 0
        }
        let rated = byBlock.compactMapValues(\.averageRPE)
        let blocks = rated.keys.sorted()
        let across =
            blocks.count > 1
            ? " · \(SummaryStat.rpe(rated[blocks[0]] ?? 0)) → "
                + "\(SummaryStat.rpe(rated[blocks[blocks.count - 1]] ?? 0)) across blocks"
            : ""
        return Line(label: "Avg RPE", strong: SummaryStat.rpe(average), rest: across)
    }

    /// The weekday missed most and how often, when it was missed more than once (NEEDS BEN 5): "Friday · 2 of the
    /// 3". On a tie, the one missed first.
    private static func mostMissed(_ missed: [Day]) -> (day: Weekday, count: Int)? {
        let counts = Dictionary(grouping: missed, by: \.weekday)
        let most = counts.values.map(\.count).max() ?? 0
        guard most > 1, let day = missed.first(where: { counts[$0.weekday]?.count == most }) else { return nil }
        return (day.weekday, most)
    }
}
