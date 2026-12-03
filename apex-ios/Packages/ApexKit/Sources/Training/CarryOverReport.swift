/// What bringing the old records over did: what it read, what it wrote, and every row it left out, with why.
/// Counts only: never a weight, a name or a note.
public struct CarryOverReport: Equatable, Sendable {
    /// Why a row did not come over.
    public enum LeftOut: Hashable, Sendable, CustomStringConvertible {
        /// The old app's own sample data.
        case sample
        /// A program row never started: no run.
        case neverStarted
        /// A run of a program this build does not have.
        case programNotHere
        /// A row of a run or session that was left out.
        case withWhatHeldIt
        /// A session on a day or in a week its program does not have here.
        case sessionNotInProgram
        /// A session with no moment it started.
        case noStart
        /// A session never finished, with nothing logged.
        case neverDone
        /// A second session of one run's week and session: the one with more logged came over.
        case doneTwice
        /// A set or protocol not done (pending, skipped, unticked): this app keeps only what was done.
        case notDone
        /// A row of the old app's exercise library no workout here names: built in here, or never logged.
        case libraryNotNeeded
        /// A second set with one exercise's set number in one session.
        case setNumberTwice
        /// An RPE outside 6 to 10.
        case ratingOutside
        /// A value the new tables cannot hold (a weight of 10,000 lb or more, a count below 0).
        case outsideTable
        /// A row repeating one that came over: a protocol ticked twice, a progression accepted twice (the later
        /// came over).
        case repeated
        /// An exercise note with no words.
        case blank
        /// A protocol the workout's session does not list.
        case protocolNotInSession
        /// An est. 1RM of no main lift here, or of no weight a table takes.
        case maxNotHere
        /// A PR: this app works them out from the sets.
        case workedOut
        /// A table this app has no home for, by its old name.
        case noHome(String)

        public var description: String {
            switch self {
            case .sample: "the old app's sample data"
            case .neverStarted: "programs never started"
            case .programNotHere: "runs of a program this build does not have"
            case .withWhatHeldIt: "rows of a run or session left out"
            case .sessionNotInProgram: "sessions on a day or week the program does not have"
            case .noStart: "sessions with no start time"
            case .neverDone: "sessions never finished, nothing logged"
            case .doneTwice: "a session done twice in one week (the fuller one came over)"
            case .notDone: "sets and protocols not done"
            case .libraryNotNeeded: "old library exercises not needed (built in here, or never logged)"
            case .setNumberTwice: "sets with a set number taken"
            case .ratingOutside: "RPEs outside 6 to 10 (their sets came over)"
            case .outsideTable: "rows with a value the new tables cannot hold"
            case .repeated: "rows repeating one that came over"
            case .blank: "exercise notes with no words"
            case .protocolNotInSession: "protocols the session does not list"
            case .maxNotHere: "est. 1RMs of no main lift here, or of no weight"
            case .workedOut: "PRs (worked out from the sets here)"
            case .noHome(let table): "\(table): no home in this app"
            }
        }
    }

    /// Rows read, by the old table's name.
    public let read: [String: Int]
    /// Records written.
    public let written: CarryOver.Counts
    /// Rows left out, by why.
    public let leftOut: [LeftOut: Int]
    /// Workouts whose old day is not their start's day in the zone given: a sign the zone was wrong.
    public let daysThatDisagree: Int
    /// Workouts that ran longer than `CarryOver.longestWorkout`, brought over ending that long after their start.
    public let capped: Int

    public init(
        read: [String: Int],
        written: CarryOver.Counts,
        leftOut: [LeftOut: Int],
        daysThatDisagree: Int,
        capped: Int = 0
    ) {
        self.read = read
        self.written = written
        self.leftOut = leftOut
        self.daysThatDisagree = daysThatDisagree
        self.capped = capped
    }

    /// The report as lines, for the lab: what was read, what came over, then each reason with its count, most first.
    public var lines: [String] {
        let made = written
        let sessions = read["sessions"] ?? 0
        let sets = read["set_logs"] ?? 0
        var lines = [
            "Read \(read["programs"] ?? 0) programs · \(sessions) sessions · \(sets) sets",
            "Wrote \(made.runs) runs · \(made.workouts) workouts · \(made.sets) sets · \(made.estimatedMaxes) est. 1RMs"
                + " · \(made.exercises) exercises added",
            "\(made.ratings) RPEs · \(made.protocols) protocols · \(made.notes) notes · \(made.answers) progressions",
        ]
        if daysThatDisagree > 0 { lines.append("\(daysThatDisagree) workouts fall on another day in this zone") }
        if capped > 0 { lines.append("\(capped) \(capped == 1 ? "workout" : "workouts") capped at two hours") }
        lines += leftOut.sorted { ($1.value, $0.key.description) < ($0.value, $1.key.description) }
            .map { "Left out \($0.value) · \($0.key)" }
        return lines
    }
}
