import Core
import Foundation
import Training

/// What Settings' Bring over old records says once the old records came over (Ben's pick 8, 2026-12-04; plan
/// import-in-the-real-app, PR 2): the import's counts in plain words. No mock draws it: its figures, its lines and
/// which reasons it says are the plan's, for Ben's eye as built. Training keeps the counts and the reasons; the
/// words are here.
public nonisolated struct BringOverReport: Equatable, Sendable {
    /// What the old file held: its programs, sessions and sets, to set beside what came over.
    public let read: String
    /// Workouts, sets, est. 1RMs and the Run tab's runs.
    public let figures: [SummaryStat]
    /// What else came over, each count that is not none, and the two signs about the workouts' times.
    public let broughtOver: [String]
    /// What was left out, most first; a reason that names its row once, with no count.
    public let leftOut: [String]

    public init(_ report: CarryOverReport) {
        let made = report.written
        let held = [
            ("programs", "program", "programs"), ("sessions", "session", "sessions"), ("set_logs", "set", "sets"),
        ]
        .map { table, one, many in
            let count = report.read[table] ?? 0
            return "\(count.formatted()) \(count == 1 ? one : many)"
        }
        read = "The old app held " + held.joined(separator: " · ")
        figures = [
            Self.figure(made.workouts, "Workouts"), Self.figure(made.sets, "Sets"),
            Self.figure(made.estimatedMaxes, "Est. 1RMs"), Self.figure(made.loggedRuns, "Runs"),
        ]
        broughtOver = [
            Self.counted(made.runs, "program", "programs"),
            Self.counted(made.ratings, "RPE", "RPEs"),
            Self.counted(made.protocols, "warm-up or protocol ticked", "warm-ups and protocols ticked"),
            Self.counted(made.notes, "note", "notes"),
            Self.counted(made.answers, "progression accepted", "progressions accepted"),
            Self.counted(
                made.exercises,
                "exercise APEX did not have, now in your library",
                "exercises APEX did not have, now in your library"),
            Self.counted(made.addedToWorkouts, "exercise added mid-workout", "exercises added mid-workout"),
            Self.counted(made.links, "resource link", "resource links"),
            Self.counted(
                report.capped,
                "workout longer than two hours, ended at two hours",
                "workouts longer than two hours, ended at two hours"),
            Self.counted(
                report.daysThatDisagree,
                "workout falls on another day in this time zone",
                "workouts fall on another day in this time zone"),
        ].compactMap(\.self)
        leftOut = report.leftOut.compactMap { reason, count in Self.said(reason, count).map { (count, $0) } }
            .sorted { ($1.0, $0.1) < ($0.0, $1.1) }
            .map(\.1)
    }

    /// "1 note", "2 notes"; nothing for none.
    private static func counted(_ count: Int, _ one: String, _ many: String) -> String? {
        count > 0 ? "\(count) \(count == 1 ? one : many)" : nil
    }

    private static func figure(_ count: Int, _ label: String) -> SummaryStat {
        SummaryStat([.number(count.formatted())], label: label)
    }

    /// The line for `count` rows left out for `reason`; none for the two that only echo another: what a session or
    /// run left out held, and old library rows no workout here needs.
    private static func said(_ reason: CarryOverReport.LeftOut, _ count: Int) -> String? {
        switch reason {
        case .withWhatHeldIt, .libraryNotNeeded: nil
        case .neverStarted(let name): "\(name), never started"
        case .programNotHere(let run):
            "\(run.name), \(days(of: run)), \(run.sessions) \(run.sessions == 1 ? "session" : "sessions"):"
                + " a program APEX does not have"
        case .noHome(let table):
            "\(count) \(oldTables[table] ?? "rows of the old \(table.replacing("_", with: " "))") (no place for them yet)"
        case .fieldNoHome(let field):
            "\(count) \(oldFields[field] ?? "old \(field.replacing("_", with: " ")) values (no place for them yet)")"
        default: rows[reason].map { "\(count) \($0)" }
        }
    }

    /// The reasons that name no row, in plain words.
    private static let rows: [CarryOverReport.LeftOut: String] = [
        .sample: "rows of the old app's sample data",
        .sessionNotInProgram: "sessions on a day or in a week the program does not have",
        .noStart: "sessions with no start time",
        .neverDone: "sessions never finished, with nothing logged",
        .doneTwice: "sessions done twice in one week (the fuller one came over)",
        .notDone: "sets and protocols not done",
        .setNumberTwice: "sets logged twice under one number",
        .ratingOutside: "RPEs outside 6 to 10 (their sets came over)",
        .outsideTable: "values too large to keep, or below zero",
        .repeated: "repeats of something that came over",
        .blank: "exercise notes with no words",
        .protocolNotInSession: "protocols the session does not list",
        .maxNotHere: "est. 1RMs of lifts APEX does not plan",
        .workedOut: "PRs (APEX works them out again from the sets)",
        .blankResource: "resources with no title or address",
        .noDistance: "runs with no distance",
        .painOutside: "pains outside 0 to 10 (their runs came over)",
    ]

    /// The old app's tables with no home here (`Store+OldRecords.swift`, `unhomedTables`, less the PRs).
    private static let oldTables = ["weekly_checkins": "weekly check-ins", "daily_health": "days of health data"]

    /// The old fields with no home here, by table and column.
    private static let oldFields = ["run_logs.session_id": "links from a run to its session"]

    /// "Mar 2 – Apr 10, 2026", "Dec 29, 2025 – Jan 4, 2026", "Dec 29, 2025".
    private static func days(of run: CarryOverReport.LeftOutRun) -> String {
        let withYear = Date.FormatStyle.dateTime.month(.abbreviated).day().year()
        guard run.lastDay != run.firstDay else { return run.firstDay.formatted(withYear) }
        let sameYear = run.firstDay.formatted(.dateTime.year()) == run.lastDay.formatted(.dateTime.year())
        let first = run.firstDay.formatted(sameYear ? .dateTime.month(.abbreviated).day() : withYear)
        return "\(first) – \(run.lastDay.formatted(withYear))"
    }
}
