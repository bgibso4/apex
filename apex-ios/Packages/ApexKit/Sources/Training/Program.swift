import Core

/// A training program as it is defined: its blocks of weeks, and the sessions of its week. A program is built into
/// the app.
public struct Program: Identifiable, Equatable, Sendable {
    public struct Week: Equatable, Sendable {
        /// A deload is a week inside a block, never a block of its own.
        public let isDeload: Bool
        /// The hardest a main lift should feel this week: every main lift of a program aims at the same. Nil when
        /// the program states none.
        public let mainLiftRPE: Int?
    }

    public struct Block: Equatable, Sendable {
        public let name: String
        /// The name's short form, written by hand for this block ("Hyp" for "Hypertrophy"): what is drawn where
        /// the name does not fit under the block's weeks. Never made from the name. Nil when the program states
        /// none (Ben, 2026-11-30: design/README.md, "Decided by Ben").
        public let shortName: String?
        public let weeks: [Week]
        /// The hardest an accessory may feel in this block and still step up. Nil when the block states none.
        public let rpeCap: Int?
        /// The block's accessory work in the program's own words ("3×10–12"). Nil when the block has none.
        public let accessories: String?

        /// A block of `weeks` weeks. With `deloadLast`, its last week is a deload. `mainLiftRPE` is what the main
        /// lifts aim at week by week, the block's first week first; a week it does not reach states none.
        public init(
            _ name: String,
            short shortName: String? = nil,
            weeks: Int,
            deloadLast: Bool = false,
            rpeCap: Int? = nil,
            accessories: String? = nil,
            mainLiftRPE: [Int] = []
        ) {
            self.name = name
            self.shortName = shortName
            self.weeks = (1...weeks).map { number in
                Week(
                    isDeload: deloadLast && number == weeks,
                    mainLiftRPE: mainLiftRPE.indices.contains(number - 1) ? mainLiftRPE[number - 1] : nil)
            }
            self.rpeCap = rpeCap
            self.accessories = accessories
        }
    }

    /// One training session of the program's week, on its weekday. Every week of a program has the same sessions:
    /// the training days belong to the program (overview-decisions, turn 21).
    public struct Session: Equatable, Sendable {
        public let name: String
        public let weekday: Weekday
        /// The protocols done before the exercises, in order.
        public let warmUp: [TrainingProtocol]
        /// The exercises in the order they are trained, a superset in one place.
        public let slots: [ExerciseSlot<SessionExercise>]
        /// The protocols done after the exercises, in order.
        public let postWorkout: [TrainingProtocol]
        /// What kind of day it is, as the program states it (History's pills and filter). Nil for a program that
        /// states none (the mocks' sample programs that draw no History).
        public let kind: SessionKind?

        /// What a workout of it is stored with (`WorkoutStorage`): its first name in lowercase with hyphens, as an
        /// exercise's id is. It never changes once a build has shipped it: a session renamed keeps its id, given
        /// as `id:`, or every workout of it loses its session. A program's are all different
        /// (`SessionShapesTests`).
        public let id: String

        /// Every exercise of the session, each member of a superset one of them.
        public var exercises: [SessionExercise] { slots.flatMap(\.members) }

        /// Whether the session trains `id` as an accessory (Progression's Accessories sheet weighs only those sets).
        public func plansAccessory(_ id: Exercise.ID) -> Bool {
            exercises.contains { $0.exercise.id == id && $0.isAccessory }
        }

        public init(
            _ name: String,
            id: String? = nil,
            on weekday: Weekday,
            kind: SessionKind? = nil,
            warmUp: [TrainingProtocol] = [],
            slots: [ExerciseSlot<SessionExercise>] = [],
            postWorkout: [TrainingProtocol] = []
        ) {
            self.name = name
            self.id = id ?? name.lowercased().split { !($0.isLetter || $0.isNumber) }.joined(separator: "-")
            self.weekday = weekday
            self.warmUp = warmUp
            self.slots = slots
            self.postWorkout = postWorkout
            self.kind = kind
        }
    }

    /// Kept in the database with every run of the program: it never changes once a build has shipped it.
    public let id: String
    public let name: String
    /// Goal and level are open lists (Library turn 3), so they are text.
    public let goal: String
    public let level: String
    /// The one-line description.
    public let line: String
    /// The body areas it works most, in its own words and order ("hips", "core", "back"). Empty when it states
    /// none: the old app's focus, on the two Pillars programs only (docs/decisions/2026-12-04-focus-tags).
    public let focus: [String]
    public let blocks: [Block]
    /// The day the program's week opens on: every view of a week of it starts there (Ben, 2026-11-29: his
    /// programs' weeks open on Sunday).
    public let weekStart: Weekday
    /// The week's sessions, in the order the program is written in.
    public let sessions: [Session]
    /// The lifts whose progression the program writes out, in the order it trains them. Each has work for every
    /// week of the program.
    public let mainLifts: [MainLift]
    /// How many accessories the program trains: counted from its sessions, the same one on two days once. A count
    /// is stated only where there are no sessions to count from (the mock's sample programs).
    public let accessoryCount: Int
    /// How long a rest is after each kind of set.
    public let rests: RestLengths

    public var weekCount: Int { blocks.reduce(0) { $0 + $1.weeks.count } }

    /// The weeks of the program that the block at `index` holds, numbered from 1 through the whole program.
    public func weeks(ofBlock index: Int) -> ClosedRange<Int> {
        let before = blocks[..<index].reduce(0) { $0 + $1.weeks.count }
        return (before + 1)...(before + blocks[index].weeks.count)
    }

    /// The block that holds week `number` of the program, by its place from 0. Nil for a number that is no week's.
    public func blockIndex(ofWeek number: Int) -> Int? {
        blocks.indices.first { weeks(ofBlock: $0).contains(number) }
    }

    /// The sessions on `weekday`, in the order the program is written in: two on one day keep that order.
    public func sessions(on weekday: Weekday) -> [Session] {
        sessions.filter { $0.weekday == weekday }
    }

    /// The week's sessions in the order they are trained when no run moves them: from the day the program's week
    /// opens on.
    package var sessionsInOrder: [Session] {
        weekStart.week.flatMap { sessions(on: $0) }
    }

    public var trainingDays: Set<Weekday> { Set(sessions.map(\.weekday)) }
    /// Two sessions on one day are one training day.
    public var daysAWeek: Int { trainingDays.count }

    public init(
        id: String,
        name: String,
        goal: String,
        level: String,
        line: String,
        focus: [String] = [],
        blocks: [Block],
        weekStart: Weekday,
        sessions: [Session],
        mainLifts: [MainLift] = [],
        accessoryCount: Int? = nil,
        rests: RestLengths = .byKind
    ) {
        self.id = id
        self.name = name
        self.goal = goal
        self.level = level
        self.line = line
        self.focus = focus
        self.blocks = blocks
        self.weekStart = weekStart
        self.sessions = sessions
        self.mainLifts = mainLifts
        self.rests = rests
        self.accessoryCount =
            accessoryCount ?? Set(sessions.flatMap(\.exercises).filter(\.isAccessory).map(\.exercise.id)).count
    }
}
