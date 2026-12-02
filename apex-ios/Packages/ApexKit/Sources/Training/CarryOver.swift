import Core
import Foundation

/// The old app's records fitted to this app's (segment 11, `docs/plans/2026-12-02-old-records.md`): its program rows
/// as runs, its sessions as finished workouts, its est. 1RMs, and a report of every row left out with why. Only
/// what this build can read comes over: a program, session or exercise it does not have never does.
public struct CarryOver: Sendable {
    /// A run of one of this build's programs, with its workouts, oldest first.
    public struct Run: Equatable, Sendable {
        public let programID: Program.ID
        public let startedOn: Day
        /// None for the run the old app was on.
        public let endedOn: Day?
        public let workouts: [WorkoutRecord]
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

        public init(
            runs: Int = 0,
            workouts: Int = 0,
            sets: Int = 0,
            ratings: Int = 0,
            protocols: Int = 0,
            notes: Int = 0,
            answers: Int = 0,
            estimatedMaxes: Int = 0
        ) {
            self.runs = runs
            self.workouts = workouts
            self.sets = sets
            self.ratings = ratings
            self.protocols = protocols
            self.notes = notes
            self.answers = answers
            self.estimatedMaxes = estimatedMaxes
        }
    }

    /// Oldest first.
    public let runs: [Run]
    /// By main lift: the est. 1RM of the latest run that has one.
    public let estimatedMaxes: [Exercise.ID: Double]
    public let report: CarryOverReport

    /// Every moment in `zone`: the old app kept none.
    public init(_ old: OldRecords, programs: [Program] = Program.builtIn, zone: TimeZone) {
        var fitting = Fitting(old: old, programs: programs, zone: zone)
        let runs = fitting.runs()
        let maxes = fitting.maxes(of: runs)
        fitting.unhomed()
        let workouts = runs.flatMap(\.workouts)
        self.runs = runs.map(\.run)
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
                estimatedMaxes: maxes.count),
            leftOut: fitting.leftOut,
            daysThatDisagree: fitting.daysThatDisagree)
    }
}

/// The fit's working state: the rows by session, and the count of what was left out so far.
private struct Fitting {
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
    private(set) var leftOut: [LeftOut: Int] = [:]
    private(set) var daysThatDisagree = 0
    private let sets: [String: [OldRecords.SetLog]]
    private let protocols: [String: [OldRecords.ProtocolRow]]
    private let notes: [String: [OldRecords.ExerciseNote]]
    private let adjustments: [String: [OldRecords.Adjustment]]

    init(old: OldRecords, programs: [Program], zone: TimeZone) {
        self.old = old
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
        for row in old.programs where !row.isSample {
            guard let day = row.activatedOn.flatMap(Day.init(iso:)) else {
                drop(.neverStarted)
                continue
            }
            guard let id = OldIDs.program(bundledID: row.bundledID, name: row.name),
                let program = programs.first(where: { $0.id == id })
            else {
                drop(.programNotHere)
                continue
            }
            started.append(Started(row: row, program: program, day: day))
        }
        let sessions = Dictionary(grouping: old.sessions.filter { !$0.isSample }, by: \.programID)
        let runIDs = Set(started.map(\.row.id))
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
        let bySession = Dictionary(grouping: candidates) { "\($0.record.week) \($0.record.sessionID)" }
        var kept: [WorkoutRecord] = []
        for group in bySession.values {
            let ranked = group.sorted {
                ($1.record.sets.count, $0.record.startedAt) < ($0.record.sets.count, $1.record.startedAt)
            }
            kept.append(ranked[0].record)
            if ranked[0].record.day.iso != ranked[0].oldDay { daysThatDisagree += 1 }
            for other in ranked.dropFirst() {
                drop(.doneTwice)
                drop(.withWhatHeldIt, other.rows)
            }
        }
        return kept.sorted { $0.startedAt < $1.startedAt }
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
        var ratings: [Exercise.ID: Int] = [:]
        for (exercise, rpe) in rpes {
            let rounded = Int(rpe.rounded())
            if (6...10).contains(rounded) { ratings[exercise] = rounded } else { drop(.ratingOutside) }
        }
        return Candidate(
            record: WorkoutRecord(
                week: session.week,
                sessionID: planned[0].id,
                startedAt: start,
                zone: zone,
                finishedAt: max(finish, start),
                sets: logged,
                ticked: ticks(of: session.id, in: planned[0]),
                ratings: ratings,
                answers: answers(of: session.id),
                notes: workoutNotes(of: session)),
            oldDay: session.date)
    }

    /// Each main lift's est. 1RM: the latest run's that has one.
    mutating func maxes(of runs: [FittedRun]) -> [Exercise.ID: Double] {
        let mainLifts = Set(programs.flatMap { $0.mainLifts.map(\.lift.id) })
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
    private static let poundsLimit = 10_000.0

    /// Whether the tables take a set's numbers (`workout_set`'s checks): a weight from 0 to under 10,000 lb, and no
    /// count below 0. A row they refuse would stop the whole import, so it is left out and counted.
    private static func fits(_ set: OldRecords.SetLog) -> Bool {
        let countsFit = [set.seconds, set.meters].allSatisfy { value in
            value.map { $0.isFinite && $0 >= 0 && $0 < Double(Int32.max) } ?? true
        }
        return (set.pounds.map { $0 >= 0 && $0 < poundsLimit } ?? true) && (set.reps.map { $0 >= 0 } ?? true)
            && countsFit
    }

    /// A moment as JavaScript's `toISOString()` writes it; nil for text that is none.
    private static func moment(_ text: String) -> Date? {
        // try?: text that is no moment is left out with its session, and the report counts it.
        (try? Date(text, strategy: Date.ISO8601FormatStyle(includingFractionalSeconds: true)))
            ?? (try? Date(text, strategy: Date.ISO8601FormatStyle()))  // try?: the same, written without fractions.
    }
}

/// What an old session holds, fitted row by row.
extension Fitting {
    /// The sets done, and each exercise's RPE: the old app wrote one to every set it rated, so the last set's.
    private mutating func loggedSets(of sessionID: String, startedAt start: Date) -> (
        [LoggedSet], [Exercise.ID: Double]
    ) {
        var logged: [LoggedSet] = []
        var rpes: [Exercise.ID: Double] = [:]
        for set in (sets[sessionID] ?? []).sorted(by: { $0.number < $1.number }) {
            guard set.status == "completed" || set.status == "completed_below" else {
                drop(.notDone)
                continue
            }
            guard let exercise = OldIDs.exercises[set.exerciseID] else {
                drop(.exerciseNotHere(set.exerciseID))
                continue
            }
            guard !logged.contains(where: { $0.exerciseID == exercise && $0.number == set.number }) else {
                drop(.setNumberTwice)
                continue
            }
            guard Self.fits(set) else {
                drop(.outsideTable)
                continue
            }
            logged.append(
                LoggedSet(
                    exerciseID: exercise,
                    number: set.number,
                    values: SetValues(
                        pounds: set.pounds,
                        reps: set.reps,
                        seconds: set.seconds.map { Int($0.rounded()) },
                        meters: set.meters.map { Int($0.rounded()) }),
                    loggedAt: set.loggedAt.flatMap(Self.moment) ?? start))
            if let rpe = set.rpe { rpes[exercise] = rpe }
        }
        return (logged, rpes)
    }

    private mutating func ticks(of sessionID: String, in session: Program.Session) -> Set<ProtocolTick> {
        var ticked: Set<ProtocolTick> = []
        for row in protocols[sessionID] ?? [] {
            guard row.completed else {
                drop(.notDone)
                continue
            }
            let part: ProtocolPart? = ["warmup": .warmUp, "conditioning": .postWorkout][row.type]
            let listed = part.map { $0 == .warmUp ? session.warmUp : session.postWorkout } ?? []
            guard let part, listed.contains(where: { $0.name == row.name }) else {
                drop(.protocolNotInSession)
                continue
            }
            if !ticked.insert(ProtocolTick(part, row.name)).inserted { drop(.repeated) }
        }
        return ticked
    }

    private mutating func workoutNotes(of session: OldRecords.Session) -> WorkoutNotes {
        var written = WorkoutNotes()
        written[nil] = session.notes ?? ""
        for note in notes[session.id] ?? [] {
            guard let exercise = OldIDs.exercises[note.exerciseID] else {
                drop(.exerciseNotHere(note.exerciseID))
                continue
            }
            guard !note.text.allSatisfy(\.isWhitespace) else {
                drop(.blank)
                continue
            }
            written[exercise] = note.text
        }
        return written
    }

    /// Each exercise's accepted progression: the latest, when one was accepted twice.
    private mutating func answers(of sessionID: String) -> [Exercise.ID: ProgressionAnswer] {
        var answers: [Exercise.ID: ProgressionAnswer] = [:]
        for row in (adjustments[sessionID] ?? []).sorted(by: { $0.createdAt < $1.createdAt }) {
            guard let exercise = OldIDs.exercises[row.exerciseID] else {
                drop(.exerciseNotHere(row.exerciseID))
                continue
            }
            guard row.newPounds > 0, row.newPounds < Self.poundsLimit else {
                drop(.outsideTable)
                continue
            }
            if answers[exercise] != nil { drop(.repeated) }
            let direction: Progression.Direction = row.reason == "easy" ? .stepUp : .stepDown
            answers[exercise] = ProgressionAnswer(Progression(direction: direction, pounds: row.newPounds), taken: true)
        }
        return answers
    }
}
