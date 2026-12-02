import Training

/// A block of a program as the Weeks list shows it: its name, which weeks it holds, and each week with its
/// sessions. Design: APEX README, Program preview ("each week shows its session count (and Deload) and opens in
/// place to its days") and Program overview ("every week grouped by block; a week opens in place").
public nonisolated struct WeeksBlock: Equatable, Identifiable, Sendable {
    public struct Week: Equatable, Identifiable, Sendable {
        /// The week's number in the program, from 1.
        public let number: Int
        /// "Week 4".
        public let title: String
        /// With no run: "4 sessions". In a run: for a week behind it, how many of its sessions are done, "3 of 5";
        /// for the one it is in, "This week"; for one ahead, the day it opens, "Aug 24", or "—" while a pause leaves
        /// it undated.
        public let note: String
        /// A week behind the run with every session done: the demo's moss check beside its count ("5 of 5"). One
        /// with any missed has none (Ben, 2026-12-01: the check is "for all the ones that we actually completed").
        public let isDone: Bool
        /// A deload week, tagged beside its title as a lift's sheet tags it (Ben, 2026-12-01), with a run or none.
        public let isDeload: Bool
        /// How the week stands in the run: one behind it is drawn grey, and the one it is in has its note in the
        /// accent. Plain with no run.
        public let fill: WeekBar.Fill
        public let sessions: [SessionLine]

        public var id: Int { number }
    }

    /// The block's place in the program, from 0.
    public let id: Int
    public let name: String
    /// "1–4", or "12" for a block of one week.
    public let range: String
    public let weeks: [Week]

    /// "Weeks 1–4", or "Week 12".
    public var note: String { weeks.count == 1 ? "Week \(range)" : "Weeks \(range)" }

    /// Every block of `program`, its weeks numbered through the whole program. With `progress`, a run of it, each
    /// week says where it stands and its sessions carry their dates.
    package static func all(of program: Program, progress: RunProgress? = nil) -> [Self] {
        let count = program.sessions.count == 1 ? "1 session" : "\(program.sessions.count) sessions"

        return program.blocks.enumerated().map { index, block in
            let numbers = program.weeks(ofBlock: index)
            return Self(
                id: index,
                name: block.name,
                range: range(numbers),
                weeks: zip(numbers, block.weeks).map { number, week in
                    guard let progress else {
                        return Week(
                            number: number,
                            title: "Week \(number)",
                            note: count,
                            isDone: false,
                            isDeload: week.isDeload,
                            fill: .plain,
                            sessions: SessionLine.week(number, of: program)
                        )
                    }
                    let fill = progress.fill(ofWeek: number)
                    let sessions = SessionLine.week(number, of: progress)
                    let done = sessions.filter(\.isDone).count
                    let note: String =
                        switch fill {
                        case .done: "\(done) of \(sessions.count)"
                        case .current: "This week"
                        case .upcoming, .paused, .plain, .logged:
                            progress.run.firstDay(ofWeek: number, of: program)?.monthAndDay ?? RunProgress.undated
                        }
                    return Week(
                        number: number,
                        title: "Week \(number)",
                        note: note,
                        isDone: fill == .done && !sessions.isEmpty && done == sessions.count,
                        isDeload: week.isDeload,
                        fill: fill,
                        sessions: sessions
                    )
                }
            )
        }
    }

    /// "1–4", or "12" for one week.
    static func range(_ weeks: ClosedRange<Int>) -> String {
        weeks.count == 1 ? "\(weeks.lowerBound)" : "\(weeks.lowerBound)–\(weeks.upperBound)"
    }
}
