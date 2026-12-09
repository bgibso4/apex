import Core
import Foundation

/// The old app's records fitted to this app's (segment 11, `docs/plans/2026-12-02-old-records.md`): its program rows
/// as runs, its sessions as finished workouts, its est. 1RMs, and a report of every row left out with why. Only
/// what this build can read comes over: a session its program here does not have never does. A run of a program it
/// does not have comes over as workouts without a program (`withoutProgram`), an exercise it does not have as an
/// added one (`added`).
public struct CarryOver: Sendable {
    /// A run of one of this build's programs, with its workouts, oldest first.
    public struct Run: Equatable, Sendable {
        public let programID: Program.ID
        public let startedOn: Day
        /// None for the run the old app was on.
        public let endedOn: Day?
        public let workouts: [WorkoutRecord]
    }

    /// An exercise the import adds for an old one this build does not have.
    public struct AddedExercise: Equatable, Sendable {
        public let id: Exercise.ID
        public let fields: ExerciseFields
    }

    /// How many records of each kind came over.
    public struct Counts: Equatable, Sendable {
        public var runs = 0
        public var workouts = 0
        public var sets = 0
        public var ratings = 0
        public var protocols = 0
        public var notes = 0
        public var answers = 0
        public var estimatedMaxes = 0
        public var exercises = 0
        /// Runs for the Run tab, from the old Run screen.
        public var loggedRuns = 0
        /// Resources' links.
        public var links = 0
        /// Exercises the old app's Add exercise put into a workout, each kept as that workout's change.
        public var addedToWorkouts = 0

        public init(
            runs: Int = 0,
            workouts: Int = 0,
            sets: Int = 0,
            ratings: Int = 0,
            protocols: Int = 0,
            notes: Int = 0,
            answers: Int = 0,
            estimatedMaxes: Int = 0,
            exercises: Int = 0,
            loggedRuns: Int = 0,
            links: Int = 0,
            addedToWorkouts: Int = 0
        ) {
            self.runs = runs
            self.workouts = workouts
            self.sets = sets
            self.ratings = ratings
            self.protocols = protocols
            self.notes = notes
            self.answers = answers
            self.estimatedMaxes = estimatedMaxes
            self.exercises = exercises
            self.loggedRuns = loggedRuns
            self.links = links
            self.addedToWorkouts = addedToWorkouts
        }
    }

    /// The longest an imported workout lasts: one that ran longer ends this long after its start. The old app could
    /// not change a workout's end, so a forgotten Finish left workouts days long (Ben, 2026-12-02 night: "any of
    /// these sessions should never have gone over two hours ... just cap at 2. when we import into the actual app we
    /// will do some more messaging"). The cutover import (segment 17) revisits it.
    public static let longestWorkout: TimeInterval = 2 * 60 * 60

    /// Oldest first.
    public let runs: [Run]
    /// Workouts without a program, oldest first: old runs' of programs this build lacks (issue 234).
    public let withoutProgram: [WorkoutRecord]
    /// By main lift: the est. 1RM of the latest run that has one.
    public let estimatedMaxes: [Exercise.ID: Double]
    /// The exercises the workouts name that this build does not have, to be written before them.
    public let added: [AddedExercise]
    /// The old Run screen's runs, for the Run tab.
    public let loggedRuns: [LoggedRun]
    /// The old exercises' resources, as Resources' links.
    public let links: [ExerciseLink]
    public let report: CarryOverReport

    /// Every moment in `zone`: the old app kept none. `newID` makes an added exercise's id. `importedAt` is when a
    /// link with no readable moment was added.
    public init(
        _ old: OldRecords,
        programs: [Program] = Program.builtIn,
        zone: TimeZone,
        importedAt: Date = .distantPast,
        newID: @escaping () -> Exercise.ID = { UUID().uuidString.lowercased() }
    ) {
        var fitting = Fitting(old: old, programs: programs, zone: zone, importedAt: importedAt, newID: newID)
        let runs = fitting.runs()
        let (withoutProgram, fromPrograms) = fitting.withoutProgram()
        let maxes = fitting.maxes(of: runs)
        fitting.unhomed()
        let loggedRuns = fitting.loggedRuns()
        let links = fitting.links()
        let workouts = runs.flatMap(\.workouts) + withoutProgram
        // Only what a kept workout or link names: an exercise of a workout left out is not made.
        let named = Set(
            workouts.flatMap {
                $0.sets.map(\.exerciseID) + $0.ratings.keys + $0.answers.keys + $0.notes.texts.keys.compactMap { $0 }
            } + links.map(\.exerciseID))
        let added = fitting.exercises.made.filter { named.contains($0.id) }
        let addedIDs = Set(added.map(\.id))
        fitting.drop(
            .libraryNotNeeded,
            old.exercises.count { !addedIDs.contains(fitting.exercises.resolved[$0.id] ?? "") })
        self.runs = runs.map(\.run)
        self.withoutProgram = withoutProgram
        self.added = added
        self.loggedRuns = loggedRuns
        self.links = links
        estimatedMaxes = maxes
        report = CarryOverReport(
            read: old.read,
            written: Counts(
                runs: runs.count,
                workouts: workouts.count,
                sets: workouts.map(\.sets.count).reduce(0, +),
                ratings: workouts.map(\.ratings.count).reduce(0, +),
                protocols: workouts.map(\.ticked.count).reduce(0, +),
                notes: workouts.map(\.notes.texts.count).reduce(0, +),
                answers: workouts.map(\.answers.count).reduce(0, +),
                estimatedMaxes: maxes.count,
                exercises: added.count,
                loggedRuns: loggedRuns.count,
                links: links.count,
                // In a workout without a program every exercise is an add: none was added to a plan.
                addedToWorkouts: runs.flatMap(\.workouts).map(\.changes.count).reduce(0, +)),
            leftOut: fitting.leftOut,
            daysThatDisagree: fitting.daysThatDisagree,
            capped: fitting.capped,
            withoutProgram: fromPrograms)
    }
}

/// The fit's working state: the rows by session, and the count of what was left out so far.
struct Fitting {
    typealias LeftOut = CarryOverReport.LeftOut

    /// A run as it is fitted: the old row's est. 1RMs ride along until they are read.
    struct FittedRun {
        let run: CarryOver.Run
        let oneRepMaxes: String?
        var workouts: [WorkoutRecord] { run.workouts }
    }

    /// An old program row this build has, and the day it was started.
    struct Started {
        let row: OldRecords.Program
        let program: Program
        let day: Day
    }

    /// A workout before a second of its session in its week is weighed against it.
    struct Candidate {
        let record: WorkoutRecord
        let oldDay: String
        /// Whether it ran longer than `CarryOver.longestWorkout` and was cut to it.
        let isCapped: Bool
        /// The rows it would write, which go with it when it is the one left out. Its own note is a column of the
        /// session's row, not a row.
        var rows: Int {
            record.sets.count + record.ticked.count + record.notes.texts.keys.count { $0 != nil }
                + record.answers.count
        }
    }

    let old: OldRecords
    let programs: [Program]
    let zone: TimeZone
    let importedAt: Date
    private(set) var leftOut: [LeftOut: Int] = [:]
    private(set) var daysThatDisagree = 0
    private(set) var capped = 0
    let sets: [String: [OldRecords.SetLog]]
    let protocols: [String: [OldRecords.ProtocolRow]]
    let notes: [String: [OldRecords.ExerciseNote]]
    let adjustments: [String: [OldRecords.Adjustment]]
    var exercises: OldExercises

    init(
        old: OldRecords,
        programs: [Program],
        zone: TimeZone,
        importedAt: Date,
        newID: @escaping () -> Exercise.ID
    ) {
        self.old = old
        self.importedAt = importedAt
        exercises = OldExercises(library: old.exercises, programs: programs, newID: newID)
        self.programs = programs
        self.zone = zone
        let samples =
            old.programs.count(where: \.isSample) + old.sessions.count(where: \.isSample)
            + old.sets.count(where: \.isSample) + old.protocols.count(where: \.isSample)
            + old.exerciseNotes.count(where: \.isSample)
        sets = Dictionary(grouping: old.sets.filter { !$0.isSample }, by: \.sessionID)
        protocols = Dictionary(grouping: old.protocols.filter { !$0.isSample }, by: \.sessionID)
        notes = Dictionary(grouping: old.exerciseNotes.filter { !$0.isSample }, by: \.sessionID)
        adjustments = Dictionary(grouping: old.adjustments, by: \.sessionID)
        drop(.sample, samples)
        // A row whose session is not in the file, or is sample data: the old app removed a session without its
        // accepted progressions, and keeps no sample mark on them.
        let sessionIDs = Set(old.sessions.filter { !$0.isSample }.map(\.id))
        let orphans: [Int] =
            sets.filter { !sessionIDs.contains($0.key) }.map(\.value.count)
            + protocols.filter { !sessionIDs.contains($0.key) }.map(\.value.count)
            + notes.filter { !sessionIDs.contains($0.key) }.map(\.value.count)
            + adjustments.filter { !sessionIDs.contains($0.key) }.map(\.value.count)
        drop(.withWhatHeldIt, orphans.reduce(0, +))
    }

    mutating func drop(_ why: LeftOut, _ count: Int = 1) {
        guard count > 0 else { return }
        leftOut[why, default: 0] += count
    }

    /// The rows an old session holds.
    private func held(by sessionID: String) -> Int {
        (sets[sessionID]?.count ?? 0) + (protocols[sessionID]?.count ?? 0) + (notes[sessionID]?.count ?? 0)
            + (adjustments[sessionID]?.count ?? 0)
    }

    mutating func runs() -> [FittedRun] {
        var started: [Started] = []
        let sessions = Dictionary(grouping: old.sessions.filter { !$0.isSample }, by: \.programID)
        for row in old.programs where !row.isSample {
            guard let day = row.activatedOn.flatMap(Day.init(iso:)) else {
                drop(.neverStarted(name: row.name))
                continue
            }
            // A program this build does not have: its sessions come over without one (`withoutProgram()`).
            guard let program = program(of: row) else { continue }
            started.append(Started(row: row, program: program, day: day))
        }
        let runIDs = Set(started.map(\.row.id) + notHere.map(\.row.id))
        for session in sessions.filter({ !runIDs.contains($0.key) }).values.joined() {
            drop(.withWhatHeldIt, 1 + held(by: session.id))
        }
        let ordered = started.sorted { ($0.day, $0.row.id) < ($1.day, $1.row.id) }
        // One run is open at most (`program_run_current`): the latest the old app called active.
        let open = ordered.last { $0.row.status == "active" }?.row.id
        return ordered.map { started in
            let (row, program, day) = (started.row, started.program, started.day)
            let workouts = kept(
                (sessions[row.id] ?? []).compactMap { candidate($0, of: program) })
            let last = row.completedOn.flatMap(Day.init(iso:)) ?? workouts.map(\.day).max() ?? day
            return FittedRun(
                run: CarryOver.Run(
                    programID: program.id,
                    startedOn: day,
                    endedOn: row.id == open ? nil : max(last, day),
                    workouts: workouts),
                oneRepMaxes: row.oneRepMaxes)
        }
    }

    /// One workout of each session of a week: the one with more logged, then the earlier. Oldest first.
    private mutating func kept(_ candidates: [Candidate]) -> [WorkoutRecord] {
        let bySession = Dictionary(grouping: candidates) { $0.record.place }
        var kept: [WorkoutRecord] = []
        for group in bySession.values {
            let ranked = group.sorted {
                ($1.record.sets.count, $0.record.startedAt) < ($0.record.sets.count, $1.record.startedAt)
            }
            kept.append(ranked[0].record)
            weigh(ranked[0])
            for other in ranked.dropFirst() {
                drop(.doneTwice)
                drop(.withWhatHeldIt, other.rows)
            }
        }
        return kept.sorted { $0.startedAt < $1.startedAt }
    }

    /// A workout kept: whether its old day is its day in the zone, and whether it was cut to two hours, are counted.
    mutating func weigh(_ kept: Candidate) {
        if kept.record.day.iso != kept.oldDay { daysThatDisagree += 1 }
        if kept.isCapped { capped += 1 }
    }

    private mutating func candidate(_ session: OldRecords.Session, of program: Program) -> Candidate? {
        guard let weekday = OldIDs.weekdays[session.dayTemplateID],
            (1...program.weekCount).contains(session.week),
            case let planned = program.sessions(on: weekday), planned.count == 1
        else {
            drop(.sessionNotInProgram)
            drop(.withWhatHeldIt, held(by: session.id))
            return nil
        }
        return candidate(
            session,
            place: SessionPlace(week: session.week, sessionID: planned[0].id),
            planned: planned[0],
            plan: program.planned(planned[0], inWeek: session.week))
    }

    /// An old session as a workout of `place` (none: without a program), `planned` its session, `plan` its week's
    /// plan as the workout is drawn; nil, counted, when it has no start or was never done.
    mutating func candidate(
        _ session: OldRecords.Session,
        place: SessionPlace?,
        planned: Program.Session,
        plan: [ExerciseSlot<PlannedExercise>]
    ) -> Candidate? {
        guard let start = session.startedAt.flatMap(Self.moment) else {
            drop(.noStart)
            drop(.withWhatHeldIt, held(by: session.id))
            return nil
        }
        let (logged, rpes) = loggedSets(of: session.id, startedAt: start)
        guard let finish = session.completedAt.flatMap(Self.moment) ?? logged.compactMap(\.loggedAt).max() else {
            drop(.neverDone)
            drop(.withWhatHeldIt, held(by: session.id) - (sets[session.id]?.count ?? 0))
            return nil
        }
        let longest = start.addingTimeInterval(CarryOver.longestWorkout)
        let end = min(max(finish, start), longest)
        var ratings: [Exercise.ID: Int] = [:]
        for (exercise, rpe) in rpes {
            let rounded = Int(rpe.rounded())
            if (6...10).contains(rounded) { ratings[exercise] = rounded } else { drop(.ratingOutside) }
        }
        return Candidate(
            record: WorkoutRecord(
                place: place,
                startedAt: start,
                zone: zone,
                finishedAt: end,
                sets: logged,
                ticked: ticks(of: session.id, in: planned),
                ratings: ratings,
                answers: answers(of: session.id),
                notes: workoutNotes(of: session),
                changes: Self.added(to: plan, from: logged)),
            oldDay: session.date,
            isCapped: finish > longest)
    }

    /// Each main lift's est. 1RM: the latest run's that has one.
    mutating func maxes(of runs: [FittedRun]) -> [Exercise.ID: Double] {
        let mainLifts = Program.mainLiftIDs(of: programs)
        var maxes: [Exercise.ID: Double] = [:]
        for text in runs.compactMap(\.oneRepMaxes) {
            // try?: a value the old app could not have written is counted, and its reason is the text itself.
            guard let values = try? JSONDecoder().decode([String: Double].self, from: Data(text.utf8)) else {
                drop(.maxNotHere)
                continue
            }
            for (oldID, pounds) in values.sorted(by: { $0.key < $1.key }) {
                guard let id = OldIDs.exercises[oldID], mainLifts.contains(id), pounds > 0, pounds < Self.poundsLimit
                else {
                    drop(.maxNotHere)
                    continue
                }
                maxes[id] = pounds
            }
        }
        return maxes
    }

    /// The tables with no home here: PRs are worked out, the rest have no place yet.
    mutating func unhomed() {
        for (table, count) in old.unhomed {
            drop(table == "personal_records" ? .workedOut : .noHome(table), count)
        }
    }

    /// The heaviest weight the tables take, and more: `pounds < 10000` in each table's check.
    static let poundsLimit = 10_000.0

    /// Whether the tables take a set's numbers (`workout_set`'s checks): a weight from 0 to under 10,000 lb, and no
    /// count below 0. A row they refuse would stop the whole import, so it is left out and counted.
    static func fits(_ set: OldRecords.SetLog) -> Bool {
        let countsFit = [set.seconds, set.meters].allSatisfy { value in
            value.map { $0.isFinite && $0 >= 0 && $0 < Double(Int32.max) } ?? true
        }
        return (set.pounds.map { $0 >= 0 && $0 < poundsLimit } ?? true) && (set.reps.map { $0 >= 0 } ?? true)
            && countsFit
    }

    /// A moment as JavaScript's `toISOString()` writes it; nil for text that is none.
    static func moment(_ text: String) -> Date? {
        // try?: text that is no moment is left out with its session, and the report counts it.
        (try? Date(text, strategy: Date.ISO8601FormatStyle(includingFractionalSeconds: true)))
            ?? (try? Date(text, strategy: Date.ISO8601FormatStyle()))  // try?: the same, written without fractions.
    }
}
