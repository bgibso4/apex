import Core
import Training

/// The Program review, the moment of finishing a program, told as a story of frames (design/export/app/review.dc.html;
/// complete-decisions, Locked; plan 2026-12-03-program-review). Every number is the Program summary's
/// (`ProgramSummary`): the review words it and computes nothing of its own. Weights go through `Measures`.
public nonisolated struct ProgramReview: Equatable, Sendable {
    /// A frame: one big thing each (2a).
    public enum Frame: Equatable, Sendable, Identifiable {
        /// "Program complete" (or "Ended in week 3"), the program's name, its weeks and dates, the block bar.
        case program(Opening)
        /// A number large, a line under it and its rows.
        case story(Story)
        /// "That was Pillars", then the creed.
        case end(eyebrow: String)

        public var id: String {
            switch self {
            case .program: "program"
            case .story(let story): story.kind.rawValue
            case .end: "end"
            }
        }
    }

    /// Frame 1.
    public struct Opening: Equatable, Sendable {
        /// "Program complete" in moss; "Ended in week 3" in grey for a run ended early (h-story-ended-early).
        public let eyebrow: String
        public let endedEarly: Bool
        public let name: String
        /// "11 weeks · Aug 3 – Oct 18"; "3 weeks · Aug 3 – Aug 20" for a run ended early.
        public let line: String
        /// One bar per block, as wide as its share of the weeks, moss over the weeks the run reached, its name under.
        public let blocks: [Block]
    }

    /// A block of the program: its name, how many weeks it has, and how many of them the run reached: all of them
    /// for a run that ran to its end, and for one ended early, up to the week it stopped in, that week counted.
    public struct Block: Equatable, Sendable {
        public let name: String
        public let weeks: Int
        public let reached: Int

        package init(name: String, weeks: Int, reached: Int) {
            self.name = name
            self.weeks = weeks
            self.reached = reached
        }
    }

    /// Which of frames 2 to 5 a story is.
    public enum StoryKind: String, Sendable {
        case showedUp, stronger, records, extraWork
    }

    /// A row's value's ink: a gain in moss, a loss or a protocol not met in grey.
    public enum Ink: Sendable {
        case text, moss, grey
    }

    /// Frames 2 to 5: a number large, a line under it and its rows.
    public struct Story: Equatable, Sendable {
        public let kind: StoryKind
        public let eyebrow: String
        /// The big number and the grey unit after it on its baseline: "52" "/55", "+60" " lb", "9" "", "4" " of 5".
        public let hero: String
        public let unit: String
        /// The hero's number, as shown, and its sign: what it counts up to from 0 as the frame arrives (r3).
        public let count: Double
        public let sign: String
        /// The grey line under it.
        public let line: String
        public let rows: [Row]
        /// The rows behind "and N more", opened in place (4c): the Personal records frame's past its first three.
        public let more: [Row]

        /// The hero part way through its count (r3): its number at `fraction` of its value, rounded to a whole one
        /// as the demo rounds each frame; the hero itself once it has counted.
        public func hero(counted fraction: Double) -> String {
            fraction >= 1 ? hero : sign + "\(Int((count * max(fraction, 0)).rounded()))"
        }
    }

    /// A row: the name, a grey detail and the value at the right.
    public struct Row: Equatable, Sendable, Identifiable {
        public let name: String
        public let detail: String
        public let value: String
        public let ink: Ink

        public var id: String { name + " · " + detail }

        package init(name: String, detail: String, value: String, ink: Ink) {
            self.name = name
            self.detail = detail
            self.value = value
            self.ink = ink
        }
    }

    /// "Pillars · program review": the line beside ✕.
    public let title: String
    public let frames: [Frame]

    /// The creed on the last frame (Launch Screen Explorations turn 2, 2a: "yeah 2a").
    public static let creed = "Mastery is a process, not a destination."
    public static let creedLine = "I am committed to the journey, knowing the path itself is the reward."

    /// The rows the Personal records frame shows before "and N more" (4c).
    private static let recordsShown = 3
    /// The main lifts under the biggest gain.
    private static let liftsShown = 3
    /// A gain's sign, the demo's "+60": the Stronger hero's, and what its count-up keeps in front.
    private static let gainSign = "+"

    /// The review of `program`'s run, from its summary, weights worded through `measures`. A frame with nothing to
    /// show is left out (NEEDS BEN 3): Stronger with no main lift gained, Personal records with none, The extra work
    /// with no protocol.
    init(_ summary: ProgramSummary, of program: Program, measures: Measures) {
        title = "\(program.name) · program review"
        let stoppedIn = summary.endedInWeek
        let opening = Opening(
            eyebrow: stoppedIn.map { "Ended in week \($0)" } ?? "Program complete",
            endedEarly: stoppedIn != nil,
            name: program.name,
            line: "\(summary.weekCount) \(summary.weekCount == 1 ? "week" : "weeks") · \(summary.top.range)",
            blocks: Self.blocks(of: summary.top.blocks, reachedThrough: stoppedIn)
        )
        let stories = [
            Self.showedUp(summary),
            Self.stronger(summary, measures),
            Self.records(summary, measures),
            Self.extraWork(summary),
        ]
        frames =
            [.program(opening)] + stories.compactMap { $0.map(Frame.story) } + [
                .end(eyebrow: "That was \(program.name)")
            ]
    }

    /// Each block's weeks, and how many of them the run reached through week `last`: every one with no `last`.
    private static func blocks(of blocks: [ProgramCard.Block], reachedThrough last: Int?) -> [Block] {
        var before = 0
        return blocks.map { block in
            let weeks = block.bars.count
            defer { before += weeks }
            let reached = last.map { min(max($0 - before, 0), weeks) } ?? weeks
            return Block(name: block.names.first ?? "", weeks: weeks, reached: reached)
        }
    }

    /// Sessions done of planned; Adherence, Best streak in sessions, Missed and the weekday missed most.
    private static func showedUp(_ summary: ProgramSummary) -> Story {
        let streak = summary.bestSessionStreak
        return Story(
            kind: .showedUp,
            eyebrow: "You showed up",
            hero: "\(summary.top.done)",
            unit: "/\(summary.top.planned)",
            count: Double(summary.top.done),
            sign: "",
            line: "sessions done",
            rows: [
                Row(name: "Adherence", detail: "", value: "\(summary.adherencePercent)%", ink: .text),
                Row(name: "Best streak", detail: streak == 1 ? "session" : "sessions", value: "\(streak)", ink: .text),
                Row(
                    name: "Missed",
                    detail: summary.mostMissedDay.map { "mostly \($0.name)s" } ?? "",
                    value: "\(summary.missedCount)",
                    ink: .text
                ),
            ],
            more: []
        )
    }

    /// The biggest main-lift gain large, then the next lifts start → end. None when no lift gained.
    private static func stronger(_ summary: ProgramSummary, _ measures: Measures) -> Story? {
        guard let biggest = summary.mainLifts.first, biggest.endPounds > biggest.startPounds else { return nil }
        let rows = summary.mainLifts.dropFirst().prefix(liftsShown).map { lift in
            let change = LiftChange.Change(lift.endPounds - lift.startPounds, typed: lift.typedChange, measures)
            return Row(
                name: lift.name, detail: Self.startToEnd(lift, measures), value: change.words, ink: Self.ink(of: change)
            )
        }
        let gain = biggest.endPounds - biggest.startPounds
        return Story(
            kind: .stronger,
            eyebrow: "Stronger",
            // Signed, as the demo's "+60".
            hero: Self.gainSign + measures.weight(gain, typed: biggest.typedChange),
            unit: " " + measures.weightUnit,
            count: measures.weightValue(gain, typed: biggest.typedChange),
            sign: Self.gainSign,
            line: "\(biggest.name), \(Self.startToEnd(biggest, measures)). Your biggest jump.",
            rows: Array(rows),
            more: []
        )
    }

    /// A gain in moss, a loss in grey, the same in the text's ink.
    private static func ink(of change: LiftChange.Change) -> Ink {
        switch change {
        case .gain: .moss
        case .loss: .grey
        case .same: .text
        }
    }

    /// "245 → 295": in kilograms, each set as typed where it was typed in kilograms (issue 262, 4).
    private static func startToEnd(_ lift: LiftChange, _ measures: Measures) -> String {
        "\(measures.load(lift.startPounds, typed: lift.startKilograms, as: lift.exercise.weight)) → "
            + measures.load(lift.endPounds, typed: lift.endKilograms, as: lift.exercise.weight)
    }

    /// The count large, the first three PRs across both lists (est. 1RMs, then rep records, as the summary lists
    /// them), the rest behind "and N more". None with no PR.
    private static func records(_ summary: ProgramSummary, _ measures: Measures) -> Story? {
        let records = summary.records
        guard !records.isEmpty else { return nil }
        let all =
            records.estimatedMaxes.map {
                Row(
                    name: $0.name,
                    detail: "Est. 1RM",
                    value: measures.wholeLoad($0.pounds, as: $0.exercise.weight),
                    ink: .text
                )
            }
            + records.repRecords.map {
                Row(
                    name: $0.name,
                    detail: $0.count == 1 ? "1 rep" : "\($0.count) reps",
                    value: $0.weight,
                    ink: .text
                )
            }
        return Story(
            kind: .records,
            eyebrow: "Personal records",
            hero: "\(all.count)",
            unit: "",
            count: Double(all.count),
            sign: "",
            line: all.count == 1 ? "PR this program" : "PRs this program",
            rows: Array(all.prefix(recordsShown)),
            more: Array(all.dropFirst(recordsShown))
        )
    }

    /// How many protocols were done in 75%+ of the sessions that held them, then each one's done of held. None
    /// with no protocol.
    private static func extraWork(_ summary: ProgramSummary) -> Story? {
        let rows = summary.protocols.flatMap { group in
            group.rows.map { row in
                Row(
                    name: row.name,
                    // "Pre-workout" → "Pre".
                    detail: String(group.title.prefix { $0 != "-" }),
                    value: "\(row.done)/\(row.held)",
                    ink: row.isMet ? .moss : .grey
                )
            }
        }
        guard !rows.isEmpty else { return nil }
        let met = rows.filter { $0.ink == .moss }.count
        return Story(
            kind: .extraWork,
            eyebrow: "The extra work",
            hero: "\(met)",
            unit: " of \(rows.count)",
            count: Double(met),
            sign: "",
            line: "protocols done in 75%+ of sessions",
            rows: rows,
            more: []
        )
    }
}
