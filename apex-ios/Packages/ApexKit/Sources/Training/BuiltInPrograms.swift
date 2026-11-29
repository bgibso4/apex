import Core

extension Program {
    /// The programs that come with the app: Ben's own, in the order he wrote them. Their weeks and sessions are the
    /// facts of those programs. Goal, level and the line come with the Library (overview-decisions, Library
    /// turns 2 and 3). An id is the program's name in lowercase with hyphens. It is what the database keeps, so
    /// it stays as it is when a name changes.
    public static let builtIn: [Program] = [
        Program(
            id: "functional-athlete",
            name: "Functional Athlete",
            goal: "Hybrid",
            level: "Intermediate",
            line: "Strength, power and conditioning, six days a week.",
            blocks: functionalAthleteBlocks,
            sessions: week(tuesday: "Run + Movement")
        ),
        Program(
            id: "pillars",
            name: "Pillars",
            goal: "Hybrid",
            level: "Intermediate",
            line: "Functional Athlete with more for hips, core and back.",
            blocks: functionalAthleteBlocks,
            sessions: week(tuesday: "Run + Hips")
        ),
        Program(
            id: "pillars-hypertrophy",
            name: "Pillars Hypertrophy",
            goal: "Hypertrophy",
            level: "Intermediate",
            line: "Six weeks of Pillars' hypertrophy block, no deload.",
            blocks: [Block("Hypertrophy", weeks: 6)],
            sessions: week(tuesday: "Run + Hips")
        ),
    ]

    /// Functional Athlete and Pillars share their weeks: Hypertrophy 1 to 4 and a deload, Strength 6 to 9 and a
    /// deload, then one week of Realization.
    private static let functionalAthleteBlocks = [
        Block("Hypertrophy", weeks: 5, deloadLast: true),
        Block("Strength", weeks: 5, deloadLast: true),
        Block("Realization", weeks: 1),
    ]

    /// Ben's week, which the three programs share but for Tuesday's session: it opens on Sunday, and Saturday is
    /// rest.
    private static func week(tuesday: String) -> [Session] {
        [
            Session("Athletic Power & Conditioning", on: .sunday),
            Session("Upper Strength · Heavy Pull", on: .monday),
            Session(tuesday, on: .tuesday),
            Session("Upper Power · Push/Explosive", on: .wednesday),
            Session("Lower Strength & Development", on: .thursday),
            Session("Athletic Lower & Agility", on: .friday),
        ]
    }
}
