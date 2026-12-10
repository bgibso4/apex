import Core
import Foundation
import Training

/// What Settings' Bring over old records says once the old records came over (Ben's pick 8, 2026-12-04; plan
/// import-in-the-real-app, PR 2): the import's counts in plain words. No mock draws it: its figures, its lines and
/// which reasons it says are the plan's, for Ben's eye as built. Training keeps the counts and the reasons; the
/// words are here.
public nonisolated struct BringOverReport: Hashable, Sendable {
    /// What the old file held: its programs, sessions and sets, to set beside what came over.
    public let read: String
    /// Workouts, sets, est. 1RMs and the Run tab's runs.
    public let figures: [Stat]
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
        // Ben, 2026-12-09 (issue 234): a program APEX lacks came over as workouts without a program.
        let withoutProgram: [String?] = report.withoutProgram.sorted { $0.key < $1.key }.map { name, count in
            Self.words(count, "workout without a program", "workouts without a program") + ", from \(name)"
        }
        broughtOver =
            ([Self.counted(made.runs, "program", "programs")] + withoutProgram + [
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
                Self.counted(made.healthDays, "day of health data", "days of health data"),
                Self.counted(
                    report.capped,
                    "workout longer than two hours, ended at two hours",
                    "workouts longer than two hours, ended at two hours"),
                Self.counted(
                    report.daysThatDisagree,
                    "workout falls on another day in this time zone",
                    "workouts fall on another day in this time zone"),
            ]).compactMap(\.self)
        leftOut = report.leftOut.compactMap { reason, count in Self.said(reason, count).map { (count, $0) } }
            .sorted { ($1.0, $0.1) < ($0.0, $1.1) }
            .map(\.1)
    }

    /// "1 note", "2 notes"; nothing for none.
    private static func counted(_ count: Int, _ one: String, _ many: String) -> String? {
        count > 0 ? words(count, one, many) : nil
    }

    /// "1 note", "1,240 notes".
    private static func words(_ count: Int, _ one: String, _ many: String) -> String {
        "\(count.formatted()) \(count == 1 ? one : many)"
    }

    private static func figure(_ count: Int, _ label: String) -> Stat {
        Stat(value: count.formatted(), label: label)
    }

    /// The line for `count` rows left out for `reason`; none for the two that only echo another: what a session or
    /// run left out held, and old library rows no workout here needs.
    private static func said(_ reason: CarryOverReport.LeftOut, _ count: Int) -> String? {
        let noPlace = " (no place for \(count == 1 ? "it" : "them") yet)"
        switch reason {
        case .withWhatHeldIt, .libraryNotNeeded: return nil
        case .neverStarted(let name): return "\(name), never started"
        case .programNotHere(let run):
            return "\(run.name), \(days(of: run)), \(words(run.sessions, "session", "sessions")):"
                + " a program APEX does not have"
        case .noHome(let table):
            let named = table.replacing("_", with: " ")
            let (one, many) = oldTables[table] ?? ("row of the old \(named)", "rows of the old \(named)")
            return words(count, one, many) + noPlace
        case .fieldNoHome(let field):
            let named = field.replacing("_", with: " ").replacing(".", with: " ")
            guard let (one, many) = oldFields[field] else {
                return words(count, "old \(named) value", "old \(named) values") + noPlace
            }
            return words(count, one, many)
        default: return rows[reason].map { one, many in words(count, one, many) }
        }
    }

    /// The reasons that name no row, in plain words: one, then many. A reason missing here is not said, so
    /// `BringOverReportTests` lists every reason.
    private static let rows: [CarryOverReport.LeftOut: (one: String, many: String)] = [
        .sample: ("row of the old app's sample data", "rows of the old app's sample data"),
        .sessionNotInProgram: (
            "session on a day or in a week the program does not have",
            "sessions on a day or in a week the program does not have"
        ),
        .noStart: ("session with no start time", "sessions with no start time"),
        .neverDone: ("session never finished, with nothing logged", "sessions never finished, with nothing logged"),
        .doneTwice: (
            "session done twice in one week (the fuller one came over)",
            "sessions done twice in one week (the fuller ones came over)"
        ),
        .notDone: ("set or protocol not done", "sets and protocols not done"),
        .setNumberTwice: ("set logged twice under one number", "sets logged twice under one number"),
        .ratingOutside: ("RPE outside 6 to 10 (its set came over)", "RPEs outside 6 to 10 (their sets came over)"),
        .outsideTable: ("value too large to keep, or below zero", "values too large to keep, or below zero"),
        .repeated: ("repeat of something that came over", "repeats of something that came over"),
        .blank: ("exercise note with no words", "exercise notes with no words"),
        .protocolNotInSession: ("protocol the session does not list", "protocols the session does not list"),
        .maxNotHere: ("est. 1RM of a lift APEX does not plan", "est. 1RMs of lifts APEX does not plan"),
        .workedOut: ("PR (APEX works it out again from the sets)", "PRs (APEX works them out again from the sets)"),
        .blankResource: ("resource with no title or address", "resources with no title or address"),
        .noDistance: ("run with no distance", "runs with no distance"),
        .painOutside: ("pain outside 0 to 10 (its run came over)", "pains outside 0 to 10 (their runs came over)"),
        .noNumbers: ("day of health data with no numbers", "days of health data with no numbers"),
        .otherSource: ("day of health data not from WHOOP", "days of health data not from WHOOP"),
        .notADay: ("day of health data on a date no calendar has", "days of health data on dates no calendar has"),
        .alreadySaved: (
            "day of health data WHOOP had already saved (WHOOP's numbers kept)",
            "days of health data WHOOP had already saved (WHOOP's numbers kept)"
        ),
    ]

    /// The old app's tables with no home here (`Store+OldRecords.swift`, `unhomedTables`, less the PRs); another
    /// is said by its old name.
    private static let oldTables = [
        "weekly_checkins": ("weekly check-in", "weekly check-ins")
    ]

    /// The old fields with no home here, by table and column.
    private static let oldFields = [
        "run_logs.session_id": ("link from a run to its session", "links from a run to its session")
    ]

    /// "Mar 2 – Apr 10, 2026", "Dec 29, 2025 – Jan 4, 2026", "Dec 29, 2025".
    private static func days(of run: CarryOverReport.LeftOutRun) -> String {
        let withYear = Date.FormatStyle.dateTime.month(.abbreviated).day().year()
        guard run.lastDay != run.firstDay else { return run.firstDay.formatted(withYear) }
        let sameYear = run.firstDay.formatted(.dateTime.year()) == run.lastDay.formatted(.dateTime.year())
        let first = run.firstDay.formatted(sameYear ? .dateTime.month(.abbreviated).day() : withYear)
        return "\(first) – \(run.lastDay.formatted(withYear))"
    }
}
