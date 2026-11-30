import Core
import Training

extension Program {
    /// The mock's six sample programs, as `design/export/app/library.dc.html` draws them. Every number is the
    /// demo's sample content; the app's own programs are `Program.builtIn`. Summit's week is the preview demo's
    /// (`preview.dc.html`) and Pillars' the overview demo's (`program.dc.html`). The demos draw the other four as a
    /// count of days only, so their sessions are numbered.
    public static let samples: [Program] = [
        Program(
            id: "pillars",
            name: "Pillars",
            goal: "Strength",
            level: "Intermediate",
            line: "Get stronger on the big four, with size along the way.",
            blocks: [
                Block("Hypertrophy", short: "Hyp", weeks: 5, deloadLast: true, rpeCap: 8, accessories: "3×10–12"),
                Block("Strength", short: "Str", weeks: 4, deloadLast: true, rpeCap: 9, accessories: "3×8"),
                Block("Peak", weeks: 2, rpeCap: 9, accessories: "2 sets"),
            ],
            weekStart: .sunday,
            sessions: [
                Session("Lower Strength · Squat", on: .monday),
                Session("Upper Strength · Heavy Push", on: .tuesday),
                Session("Upper Strength · Heavy Pull", on: .thursday),
                Session("Run + Hips", on: .friday),
                Session("Full Body · Volume", on: .saturday),
            ],
            mainLifts: [.backSquat, .benchPress, .trapBarDeadlift, .weightedPullUp]
                .map { MainLift($0, weeks: pillarsWork) },
            accessoryCount: 8
        ),
        Program(
            id: "anchor",
            name: "Anchor",
            goal: "Strength",
            level: "Intermediate",
            line: "A short strength block around squat, bench and deadlift.",
            blocks: [Block("Volume", weeks: 3), Block("Strength", short: "Str", weeks: 2), Block("Test", weeks: 1)],
            weekStart: .sunday,
            sessions: numbered(on: [.monday, .tuesday, .thursday, .friday])
        ),
        Program(
            id: "summit",
            name: "Summit",
            goal: "Strength",
            level: "Advanced",
            line: "Builds to a heavy single on each main lift.",
            blocks: [
                Block("Base", weeks: 4, deloadLast: true, rpeCap: 8, accessories: "3×10–12"),
                Block("Build", weeks: 4, deloadLast: true, rpeCap: 9, accessories: "3×8"),
                Block("Peak", weeks: 3, rpeCap: 9, accessories: "2 sets"),
                Block("Test", weeks: 1),
            ],
            weekStart: .sunday,
            sessions: [
                Session("Lower · Squat", on: .monday),
                Session("Upper · Bench", on: .tuesday),
                Session("Lower · Deadlift", on: .thursday),
                Session("Upper · Press", on: .saturday),
            ],
            mainLifts: [.backSquat, .benchPress, .deadlift, .overheadPress].map { MainLift($0, weeks: summitWork) },
            accessoryCount: 8
        ),
        Program(
            id: "foundations",
            name: "Foundations",
            goal: "General",
            level: "Beginner",
            line: "Learn the main lifts, three full-body days a week.",
            blocks: [Block("Learn", weeks: 4), Block("Build", weeks: 4, deloadLast: true)],
            weekStart: .sunday,
            sessions: numbered(on: [.monday, .wednesday, .friday])
        ),
        Program(
            id: "rebuild",
            name: "Rebuild",
            goal: "General",
            level: "All levels",
            line: "Ease back in after time off.",
            blocks: [Block("Rebuild", weeks: 4)],
            weekStart: .sunday,
            sessions: numbered(on: [.monday, .wednesday, .friday])
        ),
        Program(
            id: "engine",
            name: "Engine",
            goal: "Hybrid",
            level: "All levels",
            line: "Two lifting days and two runs a week.",
            blocks: [Block("Base", weeks: 4, deloadLast: true), Block("Build", weeks: 4)],
            weekStart: .sunday,
            sessions: numbered(on: [.monday, .tuesday, .thursday, .friday])
        ),
    ]

    /// The est. 1RMs the preview demo's Progression is drawn from, in pounds, by lift. Sample content, as every
    /// number of the demo is.
    package static let sampleMaxes: [Lift.ID: Double] = [
        Lift.backSquat.id: 368, Lift.benchPress.id: 255, Lift.deadlift.id: 425, Lift.overheadPress.id: 160,
    ]

    /// The est. 1RMs the overview demo's Progression is drawn from, in pounds, by lift. Its fourth lift, Weighted
    /// Pull-up, has none here: the demo plans it in added weight, which the app does not model, so in the app's
    /// pictures it is the lift that reads in percentages.
    package static let overviewSampleMaxes: [Lift.ID: Double] = [
        Lift.backSquat.id: 368, Lift.benchPress.id: 272, Lift.trapBarDeadlift.id: 413,
    ]

    /// Pillars' main lifts all follow the weeks the overview demo's lift sheets draw (`program.dc.html`). The demo
    /// states weights, not percentages: each percentage here is one that gives the demo's weight for all three
    /// est. 1RMs (`SampleProgramsTests` compares every one).
    private static let pillarsWork: [MainLift.Work] = [
        .sets(4, reps: 8, percent: 65), .sets(4, reps: 8, percent: 68), .sets(4, reps: 7, percent: 70.5),
        .sets(4, reps: 6, percent: 72.5), .sets(3, reps: 5, percent: 60),
        .sets(5, reps: 5, percent: 75), .sets(5, reps: 4, percent: 77.5), .sets(5, reps: 3, percent: 82),
        .sets(3, reps: 5, percent: 65),
        .sets(4, reps: 2, percent: 88.5), .sets(1, reps: 1, percent: 95),
    ]

    /// Summit's main lifts all follow the weeks the preview demo's lift sheets draw: Base, Build and Peak climbing,
    /// a deload closing the first two, then a week that tests a heavy single.
    private static let summitWork: [MainLift.Work] =
        [70, 72.5, 75].map { .sets(5, reps: 5, percent: $0) } + [.sets(3, reps: 5, percent: 60)]
        + [77.5, 80, 82.5].map { .sets(4, reps: 4, percent: $0) } + [.sets(3, reps: 3, percent: 65)]
        + [87.5, 90, 92.5].map { .sets(3, reps: 2, percent: $0) } + [.test]

    private static func numbered(on weekdays: [Weekday]) -> [Session] {
        weekdays.enumerated().map { Session("Session \($0.offset + 1)", on: $0.element) }
    }
}

extension Lift {
    /// The demos' own main lifts. None of the app's own programs trains them.
    fileprivate static let deadlift = Lift(id: "deadlift", name: "Deadlift")
    fileprivate static let trapBarDeadlift = Lift(id: "trap-bar-deadlift", name: "Trap Bar Deadlift")
    fileprivate static let weightedPullUp = Lift(id: "weighted-pull-up", name: "Weighted Pull-up")
}
