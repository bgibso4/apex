import Foundation
import Training

/// Workout complete, the screen Finish workout lands on in the Workout tab: what its earned card, its PRs and its
/// Skipped say, in words, from the finished workout's numbers (`WorkoutSummary`). Held by `WorkoutModel` until Done, never stored.
/// Design: APEX README, "Workout complete"; the live demo's Jump to · Workout complete
/// (design/export/app/live.dc.html, `sumWhen`, `sumT1`, `sumPr`).
public nonisolated struct WorkoutComplete: Equatable, Sendable {
    /// A PR: the exercise, the kind of PR (in moss), the number.
    public struct Row: Equatable, Sendable {
        public let name: String
        public let kind: String
        public let value: String
        /// How much it beat the record before by: "+6" (Ben, 2026-12-02).
        public let gain: String

        public init(name: String, kind: String, value: String, gain: String) {
            self.name = name
            self.kind = kind
            self.value = value
            self.gain = gain
        }
    }

    /// A row of Skipped, Added or Swapped: the exercise's name, and the grey line under it (a skip's reason, if one
    /// was given; "3 sets"; "for Barbell Row").
    public struct NameRow: Equatable, Sendable {
        public let name: String
        public let line: String?

        public init(name: String, line: String?) {
            self.name = name
            self.line = line
        }
    }

    /// The workout's stored id: what View session opens. Nil only for a record never read from storage.
    public let workoutID: UUID?
    /// "Pillars · Week 3 · Hypertrophy".
    public let eyebrow: String
    /// The session's name.
    public let title: String
    /// "7:02 am – 8:25 am": when it started and finished, where he was.
    public let when: String
    /// Time · PRs · Sets · Avg RPE.
    public let stats: [SummaryStat]
    /// One an exercise with a PR, in the session's order. The section shows only when it has rows.
    public let records: [Row]
    /// Every exercise with nothing logged, in the session's order. The section shows only when it has rows.
    public let skipped: [NameRow]
    /// Every exercise added with a set logged: its name and "3 sets" (the live demo's Added). Shown when it has rows;
    /// none without a program, where every exercise is one.
    public let added: [NameRow]
    /// Every exercise swapped in: its name and "for Barbell Row" (the live demo's Swapped). Shown when it has rows.
    public let swapped: [NameRow]

    /// Of `record`, finished, its PRs' weights through `measures`, the Weight setting, its exercises named as
    /// `catalog` has them. Nil for a workout in progress.
    init?(
        program: Program?,
        session: Program.Session,
        record: WorkoutRecord,
        histories: [Exercise.ID: LiftHistory],
        catalog: ExerciseCatalog,
        measures: Measures
    ) {
        guard
            let finishedAt = record.finishedAt,
            let summary = WorkoutSummary(
                program: program, session: session, record: record, histories: histories, catalog: catalog)
        else { return nil }
        workoutID = record.id
        if let program, let week = record.place?.week {
            eyebrow = [program.name, "Week \(week)", program.blockName(ofWeek: week)]
                .compactMap(\.self).joined(separator: " · ")
        } else {
            eyebrow = WithoutProgram.line
        }
        title = session.name
        when = "\(Self.time(record.startedAt, in: record.zone)) – \(Self.time(finishedAt, in: record.zone))"
        let rpe = summary.averageRPE.map(SummaryStat.rpe)
        stats = [
            SummaryStat.time(minutes: summary.minutes),
            SummaryStat([.number("\(summary.records.count)")], label: "PRs"),
            // Without a program there is no plan to count against: "10", not "10 / 21" (mock 6).
            SummaryStat(
                [.number("\(summary.setsLogged)")] + (summary.hasPlan ? [.unit(" / \(summary.setsPlanned)")] : []),
                label: "Sets"),
            SummaryStat([.number(rpe ?? RunProgress.undated)], label: "Avg RPE"),
        ]
        records = summary.records.map { record in
            let kind =
                switch record.kind {
                case .estimatedMax: "Est. 1RM PR"
                case .reps(let count, _, _): "\(count)-rep record"
                }
            return Row(
                name: record.exercise.name,
                kind: kind,
                // Plain, as the demo writes "5-rep record · 45 lb": the workout's own screens never sign (issue 375).
                value: record.kind.value(in: measures, as: .whole),
                gain: record.kind.gain(over: record.beaten, in: measures)
            )
        }
        skipped = summary.skipped.map { NameRow(name: $0.exercise.name, line: $0.reason?.title) }
        // Without a program every exercise is an add, so Added would list the whole workout: left out, as the cards'
        // Added tag is (docs/decisions/2026-12-04-workout-without-a-program, "No Added tag on its cards").
        added = (summary.hasPlan ? summary.added : []).map {
            NameRow(name: $0.exercise.name, line: $0.sets == 1 ? "1 set" : "\($0.sets) sets")
        }
        swapped = summary.swapped.map {
            NameRow(name: $0.exercise.name, line: ExerciseCard.standsFor($0.replaced, because: $0.reason))
        }
    }

    /// "7:02 am", as the demo writes it (a plain space, where the system puts a narrow one), in the zone he was in.
    static func time(_ moment: Date, in zone: TimeZone) -> String {
        var style = Date.FormatStyle(date: .omitted, time: .shortened)
        style.timeZone = zone
        style.locale = .english
        return moment.formatted(style).lowercased().replacing("\u{202F}", with: " ")
    }
}
