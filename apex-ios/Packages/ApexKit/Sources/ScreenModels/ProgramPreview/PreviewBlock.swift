import Training

/// A block of a program as the preview's Weeks list shows it: its name, which weeks it holds, and each week with
/// its sessions. Design: APEX README, Program preview ("each week shows its session count (and Deload) and opens in
/// place to its days").
public nonisolated struct PreviewBlock: Equatable, Identifiable, Sendable {
    public struct Week: Equatable, Identifiable, Sendable {
        /// The week's number in the program, from 1.
        public let number: Int
        /// "Week 4".
        public let title: String
        /// "4 sessions", and "Deload · 4 sessions" for a deload week.
        public let note: String
        public let sessions: [Session]

        public var id: Int { number }
    }

    public struct Session: Equatable, Sendable {
        /// "Mon".
        public let day: String
        public let name: String
    }

    /// The block's place in the program, from 0.
    public let id: Int
    public let name: String
    /// "1–4", or "12" for a block of one week.
    public let range: String
    public let weeks: [Week]

    /// "Weeks 1–4", or "Week 12".
    public var note: String { weeks.count == 1 ? "Week \(range)" : "Weeks \(range)" }

    /// Every block of `program`, its weeks numbered through the whole program.
    static func all(of program: Program) -> [Self] {
        // Monday first, as the day tiles are drawn. Two sessions on one day keep the order they are written in.
        let sessions = program.sessions.enumerated()
            .sorted { ($0.element.weekday, $0.offset) < ($1.element.weekday, $1.offset) }
            .map { Session(day: $0.element.weekday.short, name: $0.element.name) }
        let count = sessions.count == 1 ? "1 session" : "\(sessions.count) sessions"

        return program.blocks.enumerated().map { index, block in
            let numbers = program.weeks(ofBlock: index)
            return Self(
                id: index,
                name: block.name,
                range: range(numbers),
                weeks: zip(numbers, block.weeks).map { number, week in
                    Week(
                        number: number,
                        title: "Week \(number)",
                        note: week.isDeload ? "Deload · \(count)" : count,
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
