import Core
import Foundation

/// What bringing the old records over did: what it read, what it wrote, and every row it left out, with why.
/// Counts, and the name of a program left out (issue 234): never a weight or a note.
public struct CarryOverReport: Equatable, Sendable {
    /// A run of a program this build does not have, named so Ben knows which it was (issue 234).
    public struct LeftOutRun: Hashable, Sendable {
        /// The old program's name.
        public let name: String
        public let firstDay: Day
        /// The day it ended, else its last session's; its first day when it has neither.
        public let lastDay: Day
        public let sessions: Int

        public init(name: String, firstDay: Day, lastDay: Day, sessions: Int) {
            self.name = name
            self.firstDay = firstDay
            self.lastDay = lastDay
            self.sessions = sessions
        }
    }

    /// Why a row did not come over.
    public enum LeftOut: Hashable, Sendable {
        /// The old app's own sample data.
        case sample
        /// A program row never started, by its name: no run.
        case neverStarted(name: String)
        /// A run of a program this build does not have that brought no workout over (its sessions come over as
        /// workouts without a program).
        case programNotHere(LeftOutRun)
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
        /// A field of rows that came over with no home here, by its old table and column (`run_logs.session_id`):
        /// counted for the rows that had one.
        case fieldNoHome(String)
        /// A resource with no title or no address.
        case blankResource
        /// A run with no distance: the Run tab needs one.
        case noDistance
        /// A pain outside 0 to 10 (its run came over without it).
        case painOutside
        /// A day of health data with no number at all.
        case noNumbers
        /// A day of health data from a source other than WHOOP.
        case otherSource
        /// A day of health data on a date no calendar has.
        case notADay
        /// A day of health data WHOOP had already saved: WHOOP's numbers stay, as the fresher copy.
        case alreadySaved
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
    /// By the old program's name, how many of its workouts came over without a program: a program this build does
    /// not have (Ben, 2026-12-09, issue 234).
    public let withoutProgram: [String: Int]

    public init(
        read: [String: Int],
        written: CarryOver.Counts,
        leftOut: [LeftOut: Int],
        daysThatDisagree: Int,
        capped: Int = 0,
        withoutProgram: [String: Int] = [:]
    ) {
        self.read = read
        self.written = written
        self.leftOut = leftOut
        self.daysThatDisagree = daysThatDisagree
        self.capped = capped
        self.withoutProgram = withoutProgram
    }

    /// This report once `count` of its days of health data were not written, since WHOOP had saved those days
    /// already: they leave what was written for what was left out (`alreadySaved`).
    public func keepingSaved(_ count: Int) -> Self {
        guard count > 0 else { return self }
        var written = written
        written.healthDays -= count
        return Self(
            read: read,
            written: written,
            leftOut: leftOut.merging([.alreadySaved: count], uniquingKeysWith: +),
            daysThatDisagree: daysThatDisagree,
            capped: capped,
            withoutProgram: withoutProgram)
    }
}
