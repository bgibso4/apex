import Core
import Testing
import Training

/// What a week of a program asks in a session: `Program.planned(_:inWeek:)`.
struct PlannedSessionTests {
    private static let squat = Exercise(id: "squat", name: "Squat")
    private static let curl = Exercise(id: "curl", name: "Curl")
    private static let carry = Exercise(id: "carry", name: "Carry")
    private static let plank = Exercise(id: "plank", name: "Plank")
    private static let stranger = Exercise(id: "stranger", name: "Stranger")

    private static let session = Program.Session(
        "Lower",
        on: .monday,
        warmUp: [TrainingProtocol("Jump Rope", minutes: 3)],
        slots: [
            .single(.mainLift(squat)),
            .single(.accessory(curl, [3, 3, 2, 3].map { SetWork(sets: $0, .reps(12)) })),
            .superset([
                .work(carry, Array(repeating: SetWork(sets: 3, .meters(40)), count: 4)),
                .work(plank, Array(repeating: SetWork(sets: 3, .seconds(30)), count: 4)),
            ]),
        ])

    /// Four weeks: two working weeks and a deload in one block, then a week that tests.
    private static let program = Program(
        id: "small",
        name: "Small",
        goal: "Strength",
        level: "Beginner",
        line: "Four weeks.",
        blocks: [
            Program.Block("Base", weeks: 3, deloadLast: true, rpeCap: 8, mainLiftRPE: [7, 8, 5]),
            Program.Block("Test", weeks: 1),
        ],
        weekStart: .sunday,
        sessions: [session],
        mainLifts: [
            MainLift(
                squat,
                weeks: [
                    .sets(4, reps: 8, percent: 75), .sets(4, reps: 6, percent: 77.5), .sets(3, reps: 8, percent: 65),
                    .test,
                ])
        ]
    )

    private func planned(inWeek number: Int) -> [PlannedExercise] {
        Self.program.planned(Self.session, inWeek: number).flatMap(\.members)
    }

    @Test func aMainLiftTakesTheWeeksWorkAndTheWeeksRPE() {
        #expect(
            planned(inWeek: 2).first
                == PlannedExercise(exercise: Self.squat, sets: 4, amount: .reps(6), percent: 77.5, rpeCap: 8))
        #expect(planned(inWeek: 1).first?.rpeCap == 7)
    }

    @Test func aWeekThatTestsPlansAHeavySingleOfOneRep() {
        #expect(
            planned(inWeek: 4).first
                == PlannedExercise(exercise: Self.squat, sets: 1, amount: .reps(1), isHeavySingle: true))
    }

    @Test func anAccessoryTakesItsBlocksCapAndNoneInADeload() {
        #expect(planned(inWeek: 1)[1] == PlannedExercise(exercise: Self.curl, sets: 3, amount: .reps(12), rpeCap: 8))
        #expect(planned(inWeek: 3)[1] == PlannedExercise(exercise: Self.curl, sets: 2, amount: .reps(12)))
        // The block that tests states no cap.
        #expect(planned(inWeek: 4)[1].rpeCap == nil)
    }

    @Test func workThatFollowsNoSchemeHasNoCap() {
        #expect(planned(inWeek: 1)[2] == PlannedExercise(exercise: Self.carry, sets: 3, amount: .meters(40)))
    }

    @Test func aSupersetStaysOneSlotInItsPlace() {
        let slots = Self.program.planned(Self.session, inWeek: 1)

        #expect(slots.count == 3)
        guard case .superset(let members) = slots[2] else {
            Issue.record("The third slot is not a superset: \(slots[2])")
            return
        }
        #expect(members.map(\.exercise) == [Self.carry, Self.plank])
        #expect(members.map(\.amount) == [.meters(40), .seconds(30)])
    }

    @Test(arguments: [0, 5, -1])
    func aNumberThatIsNoWeeksPlansNothing(number: Int) {
        #expect(Self.program.planned(Self.session, inWeek: number).isEmpty)
    }

    /// A session written with a main lift the program does not list, and a list of weeks that stops short: each
    /// is left out, and what the week does state is still there.
    @Test func whatHasNoWorkForTheWeekIsLeftOut() {
        let session = Program.Session(
            "Odd",
            on: .tuesday,
            slots: [
                .single(.mainLift(Self.stranger)),
                .superset([
                    .work(Self.carry, [SetWork(sets: 3, .meters(40))]),
                    .work(Self.plank, Array(repeating: SetWork(sets: 2, .seconds(20)), count: 4)),
                ]),
            ])

        #expect(
            Self.program.planned(session, inWeek: 1).flatMap(\.members).map(\.exercise) == [Self.carry, Self.plank])
        #expect(
            Self.program.planned(session, inWeek: 2)
                == [.superset([PlannedExercise(exercise: Self.plank, sets: 2, amount: .seconds(20))])])
    }

    /// Review: a superset none of whose members has work for the week is no slot at all, never an empty one; and
    /// a main lift whose weeks stop short of the program's is left out like any other.
    @Test func aSupersetLeftWithNoMemberIsNoSlot() {
        let short = Program(
            id: "short",
            name: "Short",
            goal: "Strength",
            level: "Beginner",
            line: "Two weeks.",
            blocks: [Program.Block("Base", weeks: 2)],
            weekStart: .sunday,
            sessions: [],
            mainLifts: [MainLift(Self.squat, weeks: [.sets(3, reps: 5, percent: 70)])]
        )
        let session = Program.Session(
            "Odd",
            on: .tuesday,
            slots: [
                .single(.mainLift(Self.squat)),
                .superset([
                    .work(Self.carry, [SetWork(sets: 3, .meters(40))]),
                    .work(Self.plank, [SetWork(sets: 2, .seconds(20))]),
                ]),
            ])

        #expect(short.planned(session, inWeek: 1).count == 2)
        #expect(short.planned(session, inWeek: 2).isEmpty)
    }

    @Test func aSessionCountsEachMemberOfASuperset() {
        #expect(Self.session.exercises.map(\.exercise) == [Self.squat, Self.curl, Self.carry, Self.plank])
    }

    @Test func aProgramCountsItsAccessoriesFromItsSessions() {
        #expect(Self.program.accessoryCount == 1)
    }

    /// The mock's sample programs state a count where the demos draw no sessions to count from.
    @Test func aStatedCountOfAccessoriesStands() {
        let stated = Program(
            id: "stated",
            name: "Stated",
            goal: "Strength",
            level: "Beginner",
            line: "One week.",
            blocks: [Program.Block("Base", weeks: 1)],
            weekStart: .sunday,
            sessions: [Self.session],
            accessoryCount: 8
        )

        #expect(stated.accessoryCount == 8)
    }

    /// The same accessory on two days is one accessory.
    @Test func anAccessoryTrainedTwiceIsCountedOnce() {
        let twice = Program(
            id: "twice",
            name: "Twice",
            goal: "Strength",
            level: "Beginner",
            line: "One week.",
            blocks: [Program.Block("Base", weeks: 1)],
            weekStart: .sunday,
            sessions: [
                Program.Session(
                    "A", on: .monday, slots: [.single(.accessory(Self.curl, [SetWork(sets: 3, .reps(12))]))]),
                Program.Session(
                    "B", on: .friday, slots: [.single(.accessory(Self.curl, [SetWork(sets: 2, .reps(15))]))]),
            ]
        )

        #expect(twice.accessoryCount == 1)
    }

    /// The Accessories sheet's list: each accessory of the week once, with its first session's work, and the work
    /// of a superset's non-accessory left out; nothing for a number that is no week's.
    @Test func theWeeksAccessoriesAreEachListedOnce() {
        #expect(Self.program.accessories(inWeek: 1).map(\.exercise) == [Self.curl])
        #expect(Self.program.accessories(inWeek: 1).first?.sets == 3)
        #expect(Self.program.accessories(inWeek: 5).isEmpty)
        #expect(Self.program.accessories(inWeek: 0).isEmpty)
    }

    /// An accessory whose first session has no work that week takes the next session's, never drops out.
    @Test func anAccessoryWithNoWorkInItsFirstSessionTakesTheNext() {
        let program = Program(
            id: "late",
            name: "Late",
            goal: "Strength",
            level: "Beginner",
            line: "One week.",
            blocks: [Program.Block("Base", weeks: 1)],
            weekStart: .sunday,
            sessions: [
                Program.Session("A", on: .monday, slots: [.single(.accessory(Self.curl, []))]),
                Program.Session(
                    "B", on: .friday, slots: [.single(.accessory(Self.curl, [SetWork(sets: 2, .reps(15))]))]),
            ]
        )

        #expect(program.accessories(inWeek: 1).map(\.sets) == [2])
    }
}
