import Core
import Training

extension Program {
    /// The mock's six sample programs, as `design/export/app/library.dc.html` draws them. Every number is the
    /// demo's sample content; the app's own programs are `Program.builtIn`. Summit's week is the preview demo's
    /// (`preview.dc.html`) and Pillars' the overview demo's (`program.dc.html`). The demos draw the other four as a
    /// count of days only, so their sessions are numbered. Three of Pillars' sessions have the exercises the Workout
    /// demo lists for a session of that name (`workout.dc.html`); no demo lists the other two's, nor Summit's, so
    /// those have none. Summit, with no session to count from, states its count of accessories; Pillars' is counted
    /// from the three it has, so its Progression row says what its Accessories sheet lists (J10).
    public static let samples: [Program] = [
        pillars(heavyPull: pillarsHeavyPull),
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
        foundations(sessions: numbered(on: [.monday, .wednesday, .friday])),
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
    package static let sampleMaxes: [Exercise.ID: Double] = [
        Exercise.backSquat.id: 368, Exercise.benchPress.id: 255, Exercise.deadlift.id: 425,
        Exercise.overheadPress.id: 160,
    ]

    /// The est. 1RMs the overview demo's Progression is drawn from, in pounds, by lift. Its fourth lift, Weighted
    /// Pull-up, is planned in added weight (Ben, 2026-12-05, issue 375): its est. 1RM is of the belt's load alone.
    /// The demo's "+29 lb" in week 3 is no 5 lb step; 41 lb plans the nearest, "+30 lb".
    package static let overviewSampleMaxes: [Exercise.ID: Double] = [
        Exercise.backSquat.id: 368, Exercise.benchPress.id: 272, Exercise.trapBarDeadlift.id: 413,
        Exercise.weightedPullUp.id: 41,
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

    /// The Workout demo writes "RPE ≤ 8" under every lift it gives a cap.
    private static func pillarsRPE(weeks: Int) -> [Int] { Array(repeating: 8, count: weeks) }

    /// The same work in every week of Pillars: the Workout demo draws one week.
    private static func steady(_ sets: Int, _ amount: SetWork.Amount) -> [SetWork] {
        Array(repeating: SetWork(sets: sets, amount), count: 11)
    }

    /// The sample Foundations, with `sessions` as its week.
    private static func foundations(sessions: [Session]) -> Program {
        Program(
            id: "foundations",
            name: "Foundations",
            goal: "General",
            level: "Beginner",
            line: "Learn the main lifts, three full-body days a week.",
            blocks: [Block("Learn", weeks: 4), Block("Build", weeks: 4, deloadLast: true)],
            weekStart: .sunday,
            sessions: sessions
        )
    }

    /// The sample Pillars, with `heavyPull` as its Thursday, and Tuesday's and Saturday's exercises when given.
    private static func pillars(
        heavyPull: Session,
        heavyPush: [ExerciseSlot<SessionExercise>] = [],
        fullBody: [ExerciseSlot<SessionExercise>] = []
    ) -> Program {
        Program(
            id: "pillars",
            name: "Pillars",
            goal: "Strength",
            level: "Intermediate",
            line: "Get stronger on the big four, with size along the way.",
            // The focus mock t-b-card draws on it (docs/decisions/2026-12-04-focus-tags).
            focus: ["hips", "core", "back"],
            blocks: [
                Block(
                    "Hypertrophy",
                    short: "Hyp",
                    weeks: 5,
                    deloadLast: true,
                    rpeCap: 8,
                    accessories: "3×10–12",
                    mainLiftRPE: pillarsRPE(weeks: 5)),
                Block(
                    "Strength",
                    short: "Str",
                    weeks: 4,
                    deloadLast: true,
                    rpeCap: 9,
                    accessories: "3×8",
                    mainLiftRPE: pillarsRPE(weeks: 4)),
                Block("Peak", weeks: 2, rpeCap: 9, accessories: "2 sets", mainLiftRPE: pillarsRPE(weeks: 2)),
            ],
            weekStart: .sunday,
            sessions: [
                pillarsSquat,
                Session("Upper Strength · Heavy Push", on: .tuesday, kind: .upper, slots: heavyPush),
                heavyPull,
                pillarsRunAndHips,
                Session("Full Body · Volume", on: .saturday, kind: .fullBody, slots: fullBody),
            ],
            mainLifts: [.backSquat, .benchPress, .trapBarDeadlift, .weightedPullUp]
                .map { MainLift($0, weeks: pillarsWork) }
        )
    }

    /// The sample programs with the live demo's Timed sets switch on "Suitcase Carry, 0:45": Pillars' Upper
    /// Strength · Heavy Pull ends with a carry, 3 × 0:45 with a weight (`design/export/app/live.dc.html`, its timed
    /// card). Every other program is the same.
    public static let samplesWithCarry: [Program] =
        [pillars(heavyPull: pillarsHeavyPull.adding(.single(.accessory(.suitcaseCarry, steady(3, .seconds(45))))))]
        + samples.dropFirst()

    // periphery:ignore - the Mac tests' way in: one protocol name in both parts (LiveWorkoutProtocolStepsTests)
    /// The sample programs with Pillars' Upper Strength · Heavy Pull naming the Ankle Protocol after its workout as
    /// well as before it: one name in both parts, whose rows open apart. Every other program is the same.
    public static let samplesWithSharedProtocol: [Program] =
        [pillars(heavyPull: pillarsHeavyPull.following(with: demoWarmUp[1]))] + samples.dropFirst()

    /// The sample programs with the live demo's Timed sets switch on "Plank, to failure": Pillars' Upper Strength ·
    /// Heavy Pull ends with a Plank, 3 sets to failure (`design/export/app/live.dc.html`, its timed card). Every
    /// other program is the same.
    public static let samplesWithFailure: [Program] =
        [pillars(heavyPull: pillarsHeavyPull.adding(.single(.accessory(.plank, steady(3, .toFailure)))))]
        + samples.dropFirst()

    /// The sample programs as the History demo lists them (`design/export/app/history.dc.html`, its `T`): Pillars'
    /// Upper Strength · Heavy Push and Full Body · Volume have the exercises it counts sets of. Every other program,
    /// and Pillars' other sessions, are the same.
    public static let samplesForHistory: [Program] =
        [
            pillars(
                heavyPull: pillarsHeavyPull,
                heavyPush: [
                    .single(.mainLift(.benchPress)),
                    .single(.accessory(.overheadPress, steady(3, .reps(8)))),
                    .single(.accessory(.inclineDBPress, steady(3, .reps(10)))),
                    .single(.accessory(.dips, steady(3, .reps(10)))),
                    .single(.accessory(.tricepPushdown, steady(3, .reps(12)))),
                ],
                fullBody: [
                    .single(.mainLift(.trapBarDeadlift)),
                    .single(.accessory(.frontSquat, steady(3, .reps(8)))),
                    .single(.accessory(.dbBenchPress, steady(3, .reps(10)))),
                    .single(.accessory(.pullUp, steady(3, .reps(8)))),
                    .single(.accessory(.walkingLunge, steady(3, .reps(10)))),
                ])
        ] + samples.dropFirst().map { $0.id == "foundations" ? historyFoundations : $0 }

    /// Foundations as the History demo lists it (its `FT`): three full-body days, A, B and C.
    private static let historyFoundations = foundations(sessions: [
        Session(
            "Foundations · A",
            on: .monday,
            kind: .fullBody,
            slots: [
                .single(.accessory(.gobletSquat, steady(3, .reps(10)))),
                .single(.accessory(.pushUp, steady(3, .reps(12)))),
                .single(.accessory(.dbRow, steady(3, .reps(10)))),
                .single(.accessory(.deadBug, steady(3, .reps(10)))),
            ]),
        Session(
            "Foundations · B",
            on: .wednesday,
            kind: .fullBody,
            slots: [
                .single(.accessory(.deadlift, steady(3, .reps(6)))),
                .single(.accessory(.overheadPress, steady(3, .reps(8)))),
                .single(.accessory(.latPulldown, steady(3, .reps(10)))),
            ]),
        Session(
            "Foundations · C",
            on: .friday,
            kind: .fullBody,
            slots: [
                .single(.accessory(.splitSquat, steady(3, .reps(8)))),
                .single(.accessory(.benchPress, steady(3, .reps(8)))),
                .single(.accessory(.cableRow, steady(3, .reps(10)))),
            ]),
    ])

    /// The warm-up and the post-workout protocols the Workout demo lists under every session, "12 min" of
    /// warm-up among them.
    /// Their steps are the live demo's, word for word (`app/live.dc.html`, `warm` and `post`).
    private static let demoWarmUp = [
        TrainingProtocol("Jump Rope", minutes: 3, steps: [.init("Jump Rope", dose: "3 min continuous")]),
        TrainingProtocol(
            "Ankle Protocol",
            minutes: 5,
            detail: "5 exercises",
            steps: [
                .init("Plantar Fascia Roll", dose: "30 sec a foot"),
                .init("Short Foot Exercise", dose: "2 × 8 sec holds"),
                .init("Toe Yoga", dose: "1 × 8"),
                .init("Wall Ankle Mobilization", dose: "8 each way, each side"),
                .init("Single-Leg Balance, Eyes Closed", dose: "2 × 15 sec a side"),
            ]),
        TrainingProtocol(
            "Dynamic Warm-up",
            minutes: 4,
            detail: "Pick 3 to 5",
            steps: [
                .init("Leg Swing", dose: "10 a side"),
                .init("World's Greatest Stretch", dose: "5 a side"),
                .init("Inchworm", dose: "6"),
                .init("Band Pull-Apart", dose: "15"),
                .init("Scap Push-up", dose: "10"),
            ]),
    ]
    private static let demoPostWorkout = [
        TrainingProtocol(
            "Hip Mobility",
            minutes: 6,
            steps: [.init("90/90 Hip Switch", dose: "10"), .init("Couch Stretch", dose: "60 sec a side")]),
        TrainingProtocol(
            "Dead Hang",
            minutes: 2,
            detail: "2 × 45 sec",
            steps: [.init("Dead Hang", dose: "2 × 45 sec")]),
    ]

    /// The Workout demo's Monday.
    private static let pillarsSquat = Session(
        "Lower Strength · Squat",
        on: .monday,
        kind: .lower,
        warmUp: demoWarmUp,
        slots: [
            .single(.mainLift(.backSquat)),
            .single(.accessory(.romanianDeadlift, steady(3, .reps(8)))),
            .single(.accessory(.walkingLunge, steady(3, .reps(10)))),
            .single(.accessory(.legCurl, steady(3, .reps(12)))),
            .single(.accessory(.calfRaise, steady(4, .reps(12)))),
            .single(.work(.pallofPress, steady(3, .reps(10)))),
        ],
        postWorkout: demoPostWorkout)

    /// The Workout demo's Thursday, the day the mocks are drawn on. Weighted Pull-up is one of the sample's main
    /// lifts (the overview demo's), so its row follows the lift's weeks where the Workout demo draws 4 × 5.
    private static let pillarsHeavyPull = Session(
        "Upper Strength · Heavy Pull",
        on: .thursday,
        kind: .upper,
        warmUp: demoWarmUp,
        slots: [
            .single(.mainLift(.weightedPullUp)),
            .single(.accessory(.barbellRow, steady(4, .reps(8)))),
            .single(.accessory(.overheadPress, steady(3, .reps(6)))),
            .superset([
                .work(.plyoPushUp, steady(3, .reps(8))),
                .work(.copenhagenPlank, steady(3, .seconds(30))),
            ]),
            .single(.accessory(.hammerCurl, steady(4, .reps(12)))),
        ],
        postWorkout: demoPostWorkout)

    /// The Workout demo's Run + Hips, which it draws on Tuesday and the overview demo on Friday.
    private static let pillarsRunAndHips = Session(
        "Run + Hips",
        on: .friday,
        kind: .run,
        warmUp: demoWarmUp,
        slots: [
            .single(.work(.easyRun, steady(1, .seconds(1800)))),
            .single(.work(.hipCARs, steady(2, .reps(8)))),
            .single(.work(.hipSwitch, steady(2, .reps(10)))),
            .single(.work(.copenhagenPlank, steady(3, .seconds(20)))),
            .single(.work(.couchStretch, steady(2, .seconds(60)))),
        ],
        postWorkout: demoPostWorkout)

    private static func numbered(on weekdays: [Weekday]) -> [Session] {
        weekdays.enumerated().map { Session("Session \($0.offset + 1)", on: $0.element, kind: .fullBody) }
    }
}

extension Exercise {
    /// The demos' own main lifts, each taking a weight as the app's own main lifts do. None of the app's own programs
    /// trains them.
    fileprivate static let deadlift = Exercise(id: "deadlift", name: "Deadlift", weight: .whole)
    fileprivate static let trapBarDeadlift = Exercise(
        id: "trap-bar-deadlift", name: "Trap Bar Deadlift", weight: .whole)

    /// The Workout demo's own exercises.
    fileprivate static let walkingLunge = Exercise(id: "walking-lunge", name: "Walking Lunge")
    fileprivate static let legCurl = Exercise(id: "leg-curl", name: "Leg Curl")
    fileprivate static let calfRaise = Exercise(id: "calf-raise", name: "Calf Raise")
    fileprivate static let pallofPress = Exercise(id: "pallof-press", name: "Pallof Press")
    fileprivate static let hammerCurl = Exercise(id: "hammer-curl", name: "Hammer Curl", weight: .whole)
    fileprivate static let hipCARs = Exercise(id: "hip-cars", name: "Hip CARs")
    fileprivate static let hipSwitch = Exercise(id: "90-90-hip-switch", name: "90/90 Hip Switch")
    fileprivate static let couchStretch = Exercise(
        id: "couch-stretch", name: "Couch Stretch", countedBy: .time(clock: .hold))
    /// The History demo's own exercises.
    fileprivate static let frontSquat = Exercise(id: "front-squat", name: "Front Squat", weight: .whole)
    fileprivate static let dbBenchPress = Exercise(id: "db-bench-press", name: "DB Bench Press", weight: .whole)
    fileprivate static let pullUp = Exercise(id: "pull-up", name: "Pull-up")
    fileprivate static let gobletSquat = Exercise(id: "goblet-squat", name: "Goblet Squat", weight: .whole)
    fileprivate static let pushUp = Exercise(id: "push-up", name: "Push-up")
    fileprivate static let dbRow = Exercise(id: "db-row", name: "DB Row", weight: .whole)
    fileprivate static let deadBug = Exercise(id: "dead-bug", name: "Dead Bug")
    fileprivate static let splitSquat = Exercise(id: "split-squat", name: "Split Squat", weight: .whole)
    fileprivate static let cableRow = Exercise(id: "cable-row", name: "Cable Row", weight: .whole)
    /// The live demo's timed card with its Timed sets switch on "Suitcase Carry, 0:45".
    fileprivate static let suitcaseCarry = Exercise(
        id: "suitcase-carry",
        name: "Suitcase Carry",
        countedBy: .time(clock: .hold),
        weight: .whole,
        // A step of 15 s: the README's "Felt easy. Go to 1:00?" from 0:45 (`:124`).
        progressionStep: 15
    )
    /// The live demo's timed card with its Timed sets switch on "Plank, to failure".
    fileprivate static let plank = Exercise(id: "plank", name: "Plank", countedBy: .time(clock: .hold))
}

extension Program.Session {
    /// The same session with `slot` after its exercises.
    fileprivate func adding(_ slot: ExerciseSlot<SessionExercise>) -> Self {
        Self(name, id: id, on: weekday, kind: kind, warmUp: warmUp, slots: slots + [slot], postWorkout: postWorkout)
    }

    // periphery:ignore - builds `samplesWithSharedProtocol`, which only the Mac tests read
    /// The same session with `training` after its post-workout protocols.
    fileprivate func following(with training: TrainingProtocol) -> Self {
        Self(name, id: id, on: weekday, kind: kind, warmUp: warmUp, slots: slots, postWorkout: postWorkout + [training])
    }
}
