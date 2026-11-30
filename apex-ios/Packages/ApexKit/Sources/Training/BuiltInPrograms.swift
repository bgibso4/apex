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
            weekStart: .sunday,
            sessions: week(tuesday: "Run + Movement"),
            mainLifts: [.backSquat, .benchPress, .barbellRow, .overheadPress, .zercherSquat, .romanianDeadlift]
                .map { MainLift($0, weeks: functionalAthleteWork) },
            accessoryCount: 15
        ),
        Program(
            id: "pillars",
            name: "Pillars",
            goal: "Hybrid",
            level: "Intermediate",
            line: "Functional Athlete with more for hips, core and back.",
            blocks: functionalAthleteBlocks,
            weekStart: .sunday,
            sessions: week(tuesday: "Run + Hips"),
            mainLifts: [.backSquat, .inclineBenchPress, .barbellRow, .overheadPress, .zercherSquat, .romanianDeadlift]
                .map { MainLift($0, weeks: functionalAthleteWork) },
            accessoryCount: 17
        ),
        Program(
            id: "pillars-hypertrophy",
            name: "Pillars Hypertrophy",
            goal: "Hypertrophy",
            level: "Intermediate",
            line: "Six weeks of Pillars' hypertrophy block, no deload.",
            blocks: [
                Block("Hypertrophy", short: "Hyp", weeks: 6, rpeCap: accessoryRPECap, accessories: accessories)
            ],
            weekStart: .sunday,
            sessions: week(tuesday: "Run + Hips"),
            mainLifts: [
                MainLift(.backSquat, weeks: hypertrophyWork(79, 81, 83, 84)),
                MainLift(.inclineBenchPress, weeks: hypertrophyWork(77, 79, 81, 83)),
                MainLift(.barbellRow, weeks: hypertrophyWork(74, 76, 78, 80)),
                MainLift(.overheadPress, weeks: hypertrophyWork(75, 77, 79, 81)),
                MainLift(.zercherSquat, weeks: hypertrophyWork(77, 79, 81, 83)),
                MainLift(.romanianDeadlift, weeks: hypertrophyWork(75, 77, 79, 81)),
            ],
            accessoryCount: 18
        ),
    ]

    /// Ben's accessories are three sets each (one is four) at a fixed 8 to 15 reps, and he rates them RPE 7 to 8.
    /// His Realization week states no rating.
    private static let accessories = "3×8–15"
    private static let accessoryRPECap = 8

    /// Functional Athlete and Pillars share their weeks: Hypertrophy 1 to 4 and a deload, Strength 6 to 9 and a
    /// deload, then one week of Realization. The short forms are Ben's (2026-11-30).
    private static let functionalAthleteBlocks = [
        Block(
            "Hypertrophy", short: "Hyp", weeks: 5, deloadLast: true, rpeCap: accessoryRPECap, accessories: accessories),
        Block("Strength", short: "Str", weeks: 5, deloadLast: true, rpeCap: accessoryRPECap, accessories: accessories),
        Block("Realization", short: "Rlz", weeks: 1, accessories: accessories),
    ]

    /// Functional Athlete and Pillars give every main lift the same work each week: 4×8 climbing and a deload, 4×5
    /// climbing and a deload, then 3×3.
    private static let functionalAthleteWork: [MainLift.Work] =
        [75, 77, 79, 81].map { .sets(4, reps: 8, percent: $0) } + [.sets(3, reps: 8, percent: 65)]
        + [80, 83, 85, 87].map { .sets(4, reps: 5, percent: $0) } + [.sets(3, reps: 5, percent: 70)]
        + [.sets(3, reps: 3, percent: 90)]

    /// Pillars Hypertrophy is 4×8 every week, each lift at its own percentages: four weeks climbing, then weeks
    /// 3 and 4 again.
    private static func hypertrophyWork(_ one: Double, _ two: Double, _ three: Double, _ four: Double) -> [MainLift
        .Work]
    {
        [one, two, three, four, three, four].map { .sets(4, reps: 8, percent: $0) }
    }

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
