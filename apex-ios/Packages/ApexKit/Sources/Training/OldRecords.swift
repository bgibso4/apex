/// What the old app's database file holds that the import reads, as the old app wrote it: its ids, its names, its
/// text for moments and days. `Store` reads it from the file; `CarryOver` fits it to this app's records. Nothing here
/// shapes a table (AGENTS.md, "Data": the old app never shapes a table).
public struct OldRecords: Sendable {
    /// A row of `programs`: in the old app each is one run of a program (Restart copies the row).
    public struct Program: Sendable {
        public var id: String
        public var bundledID: String?
        public var name: String
        /// `active`, `completed`, `archived` or `inactive`.
        public var status: String
        /// The phone's local day it was started, `2026-08-03`. None for a program never started.
        public var activatedOn: String?
        public var completedOn: String?
        /// Its est. 1RMs: JSON of an old lift id to pounds.
        public var oneRepMaxes: String?
        public var isSample: Bool

        public init(
            id: String,
            bundledID: String?,
            name: String,
            status: String,
            activatedOn: String?,
            completedOn: String? = nil,
            oneRepMaxes: String? = nil,
            isSample: Bool = false
        ) {
            self.id = id
            self.bundledID = bundledID
            self.name = name
            self.status = status
            self.activatedOn = activatedOn
            self.completedOn = completedOn
            self.oneRepMaxes = oneRepMaxes
            self.isSample = isSample
        }
    }

    /// A row of `sessions`: one workout.
    public struct Session: Sendable {
        public var id: String
        public var programID: String
        public var week: Int
        /// The day of the program's week template: a weekday's name, `monday`.
        public var dayTemplateID: String
        /// The phone's local day it was done on.
        public var date: String
        public var notes: String?
        /// UTC, as JavaScript's `toISOString()` writes it.
        public var startedAt: String?
        public var completedAt: String?
        public var isSample: Bool

        public init(
            id: String,
            programID: String,
            week: Int,
            dayTemplateID: String,
            date: String,
            notes: String? = nil,
            startedAt: String?,
            completedAt: String?,
            isSample: Bool = false
        ) {
            self.id = id
            self.programID = programID
            self.week = week
            self.dayTemplateID = dayTemplateID
            self.date = date
            self.notes = notes
            self.startedAt = startedAt
            self.completedAt = completedAt
            self.isSample = isSample
        }
    }

    /// A row of `set_logs`. Its numbers are the ones done (`actual_…`); a duration and a time are both seconds,
    /// a distance meters.
    public struct SetLog: Sendable {
        public var sessionID: String
        public var exerciseID: String
        public var number: Int
        public var pounds: Double?
        public var reps: Int?
        public var meters: Double?
        public var seconds: Double?
        public var rpe: Double?
        /// `pending`, `completed`, `completed_below` or `skipped`.
        public var status: String
        public var loggedAt: String?
        public var isSample: Bool

        public init(
            sessionID: String,
            exerciseID: String,
            number: Int,
            pounds: Double? = nil,
            reps: Int? = nil,
            meters: Double? = nil,
            seconds: Double? = nil,
            rpe: Double? = nil,
            status: String,
            loggedAt: String?,
            isSample: Bool = false
        ) {
            self.sessionID = sessionID
            self.exerciseID = exerciseID
            self.number = number
            self.pounds = pounds
            self.reps = reps
            self.meters = meters
            self.seconds = seconds
            self.rpe = rpe
            self.status = status
            self.loggedAt = loggedAt
            self.isSample = isSample
        }
    }

    /// A row of `session_protocols`.
    public struct ProtocolRow: Sendable {
        public var sessionID: String
        /// `warmup` or `conditioning`.
        public var type: String
        public var name: String
        public var completed: Bool
        public var isSample: Bool

        public init(sessionID: String, type: String, name: String, completed: Bool, isSample: Bool = false) {
            self.sessionID = sessionID
            self.type = type
            self.name = name
            self.completed = completed
            self.isSample = isSample
        }
    }

    /// A row of `exercise_notes`.
    public struct ExerciseNote: Sendable {
        public var sessionID: String
        public var exerciseID: String
        public var text: String
        public var isSample: Bool

        public init(sessionID: String, exerciseID: String, text: String, isSample: Bool = false) {
            self.sessionID = sessionID
            self.exerciseID = exerciseID
            self.text = text
            self.isSample = isSample
        }
    }

    /// A row of `weight_adjustments`: a progression prompt Ben accepted.
    public struct Adjustment: Sendable {
        public var sessionID: String
        public var exerciseID: String
        public var newPounds: Double
        /// `easy` (a step up) or `misses` (a step down).
        public var reason: String
        /// SQLite's `datetime('now')`: only its order is used.
        public var createdAt: String

        public init(sessionID: String, exerciseID: String, newPounds: Double, reason: String, createdAt: String) {
            self.sessionID = sessionID
            self.exerciseID = exerciseID
            self.newPounds = newPounds
            self.reason = reason
            self.createdAt = createdAt
        }
    }

    public var programs: [Program]
    public var sessions: [Session]
    public var sets: [SetLog]
    public var protocols: [ProtocolRow]
    public var exerciseNotes: [ExerciseNote]
    public var adjustments: [Adjustment]
    /// The rows of each table this app has no home for, by the old table's name (`run_logs`).
    public var unhomed: [String: Int]

    public init(
        programs: [Program] = [],
        sessions: [Session] = [],
        sets: [SetLog] = [],
        protocols: [ProtocolRow] = [],
        exerciseNotes: [ExerciseNote] = [],
        adjustments: [Adjustment] = [],
        unhomed: [String: Int] = [:]
    ) {
        self.programs = programs
        self.sessions = sessions
        self.sets = sets
        self.protocols = protocols
        self.exerciseNotes = exerciseNotes
        self.adjustments = adjustments
        self.unhomed = unhomed
    }

    /// How many rows of each old table were read.
    public var read: [String: Int] {
        unhomed.merging(
            [
                "programs": programs.count, "sessions": sessions.count, "set_logs": sets.count,
                "session_protocols": protocols.count, "exercise_notes": exerciseNotes.count,
                "weight_adjustments": adjustments.count,
            ]
        ) { $1 }
    }
}
