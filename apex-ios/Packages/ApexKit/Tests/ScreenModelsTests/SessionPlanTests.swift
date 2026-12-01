import Core
import ScreenModels
import TestSupport
import Testing
import Training

/// A session laid out: the Workout demo's rows on the sample Pillars, and the shapes Ben's own programs bring.
struct SessionPlanTests {
    /// The sample Pillars' session on `weekday`, laid out for week `number`.
    private func sample(
        _ weekday: Weekday, week number: Int = 3, maxes: [Exercise.ID: Double] = [:]
    ) throws -> SessionPlan {
        let pillars = try Program.sample("pillars")
        return SessionPlan(of: pillars.sessions(on: weekday), inWeek: number, of: pillars, maxes: maxes)
    }

    /// Ben's Pillars' session on `weekday`, laid out for week `number`.
    private func pillars(_ weekday: Weekday, week number: Int = 1) throws -> SessionPlan {
        let pillars = try #require(Program.builtIn.first { $0.id == "pillars" })
        return SessionPlan(of: pillars.sessions(on: weekday), inWeek: number, of: pillars, maxes: [:])
    }

    private func rows(of group: PlanSection.Group) -> [PlanRow] {
        switch group {
        case .rows(let rows), .superset(_, let rows): rows
        }
    }

    @Test func thursdayIsTheDemosThreeLists() throws {
        let plan = try sample(.thursday)

        #expect(SessionPlan.count(of: try Program.sample("pillars").sessions(on: .thursday)) == "6 exercises")
        #expect(plan.sections.map(\.title) == ["Warm-up", "Exercises", "Post-workout"])
        #expect(plan.sections.map(\.note) == ["about 12 min", nil, nil])
        #expect(
            plan.sections[0].groups == [
                .rows([
                    PlanRow(name: "Jump Rope", amount: "3 min"),
                    PlanRow(name: "Ankle Protocol", amount: "5 exercises"),
                    PlanRow(name: "Dynamic Warm-up", amount: "Pick 3 to 5"),
                ])
            ])
        #expect(
            plan.sections[2].groups == [
                .rows([
                    PlanRow(name: "Hip Mobility", amount: "6 min"), PlanRow(name: "Dead Hang", amount: "2 × 45 sec"),
                ])
            ])
    }

    /// A superset stays inside the Exercises card, between the rows before and after it; its label says the rounds
    /// and each row one round's amount.
    @Test func aSupersetIsAGroupBetweenTheRows() throws {
        let exercises = try sample(.thursday).sections[1]

        #expect(
            exercises.groups == [
                .rows([
                    PlanRow(name: "Weighted Pull-up", amount: "4 × 7", note: "70.5% · RPE ≤ 8"),
                    PlanRow(name: "Barbell Row", amount: "4 × 8", note: "RPE ≤ 8"),
                    PlanRow(name: "Overhead Press", amount: "3 × 6", note: "RPE ≤ 8"),
                ]),
                .superset(
                    rounds: "3 rounds",
                    rows: [
                        PlanRow(name: "Plyo Push-up", amount: "8"), PlanRow(name: "Copenhagen Plank", amount: "30 sec"),
                    ]
                ),
                .rows([PlanRow(name: "Hammer Curl", amount: "4 × 12", note: "RPE ≤ 8")]),
            ])
    }

    /// A main lift with an est. 1RM plans its weight, to the nearest 5 lb, and still says its percentage; with
    /// none it says the percentage alone. An accessory never has a weight: nothing records his last session yet.
    @Test func aMainLiftPlansItsWeightFromItsMax() throws {
        let withMax = try sample(.monday, maxes: Program.overviewSampleMaxes).sections[1]
        let without = try sample(.monday).sections[1]

        #expect(
            rows(of: withMax.groups[0])[0]
                == PlanRow(name: "Back Squat", amount: "4 × 7 · 260 lb", note: "70.5% · RPE ≤ 8"))
        #expect(rows(of: without.groups[0])[0] == PlanRow(name: "Back Squat", amount: "4 × 7", note: "70.5% · RPE ≤ 8"))
        #expect(rows(of: withMax.groups[0])[1] == PlanRow(name: "Romanian Deadlift", amount: "3 × 8", note: "RPE ≤ 8"))
        // Work that follows no scheme has nothing under its amount.
        #expect(rows(of: withMax.groups[0])[5] == PlanRow(name: "Pallof Press", amount: "3 × 10"))
    }

    /// One set of reps still says so: the sample's last week is one single at 95%.
    @Test func oneSetOfRepsIsWrittenAsOneTimesOne() throws {
        let last = try sample(.monday, week: 11, maxes: Program.overviewSampleMaxes).sections[1]

        #expect(
            rows(of: last.groups[0])[0] == PlanRow(name: "Back Squat", amount: "1 × 1 · 350 lb", note: "95% · RPE ≤ 8"))
    }

    /// Review focus: in a deload a main lift follows its own week and an accessory loses its cap.
    @Test func aDeloadWeekHasNoCapOnItsAccessories() throws {
        let deload = try sample(.thursday, week: 5).sections[1]

        #expect(
            rows(of: deload.groups[0])[0] == PlanRow(name: "Weighted Pull-up", amount: "3 × 5", note: "60% · RPE ≤ 8"))
        #expect(rows(of: deload.groups[0])[1] == PlanRow(name: "Barbell Row", amount: "4 × 8"))
    }

    /// One run or one hold is its time alone; a time of two minutes or more is written in minutes.
    @Test func aTimeIsWrittenInSecondsOrMinutes() throws {
        let friday = try rows(of: sample(.friday).sections[1].groups[0])

        #expect(friday.map(\.amount) == ["30 min", "2 × 8", "2 × 10", "3 × 20 sec", "2 × 60 sec"])
        let tuesday = try pillars(.tuesday).sections[1]
        #expect(rows(of: tuesday.groups[0]) == [PlanRow(name: "Easy Run", amount: "15 min")])
        #expect(rows(of: tuesday.groups[2]).map(\.amount) == ["2 × 8 per side", "6 min 30 sec"])
    }

    /// His Sunday: a set of one where his definition says what a set is in a note, a circuit in meters and reps,
    /// a warm-up of 18 minutes, and no post-workout list: the circuit is the conditioning, and no finisher follows.
    @Test func bensSundayHasItsCircuitAndNoPostWorkout() throws {
        let sunday = try pillars(.sunday)

        let sessions = try #require(Program.builtIn.first { $0.id == "pillars" }).sessions(on: .sunday)
        #expect(SessionPlan.count(of: sessions) == "8 exercises")
        #expect(sunday.sections.map(\.title) == ["Warm-up", "Exercises"])
        #expect(sunday.sections[0].note == "about 18 min")
        #expect(
            rows(of: sunday.sections[0].groups[0]).map(\.amount) == ["3 min", "8 exercises", "Pick 3 to 5"])
        #expect(
            sunday.sections[1].groups == [
                .rows([
                    PlanRow(name: "Back Squat", amount: "4 × 8", note: "75% · RPE ≤ 7"),
                    PlanRow(name: "Trap Bar Squat to Box Jump", amount: "4 × 3", note: "then 1 box jump"),
                ]),
                .superset(
                    rounds: "3 rounds",
                    rows: [
                        PlanRow(name: "SkiErg Intervals", amount: "250 m"),
                        PlanRow(name: "Farmer's Carry", amount: "60 m"),
                        PlanRow(name: "KB Swings (Heavy)", amount: "10"),
                        PlanRow(name: "Sprints", amount: "80 m"),
                    ]
                ),
                .rows([
                    PlanRow(name: "Lying Leg Curl", amount: "3 × 15", note: "RPE ≤ 8"),
                    PlanRow(name: "Core Circuit", amount: "3 rounds", note: "2-3 exercises"),
                ]),
            ])
    }

    /// His Friday's landmine pair is three sets of one and two of the other: no number of rounds is true of it, so
    /// the label has none and each row keeps its own sets.
    @Test func aSupersetWhoseSetsDifferHasNoRounds() throws {
        let friday = try pillars(.friday).sections[1]

        #expect(
            friday.groups[1]
                == .superset(
                    rounds: nil,
                    rows: [
                        PlanRow(name: "Landmine Explosive Row", amount: "3 × 12"),
                        PlanRow(name: "Landmine Rotation", amount: "2 × 8 per side"),
                    ]
                ))
    }

    /// A week that tests a main lift plans no sets of reps and no weight.
    @Test func aWeekThatTestsIsAHeavySingle() {
        let squat = Exercise(id: "squat", name: "Squat")
        let session = Program.Session("Test day", on: .monday, slots: [.single(.mainLift(squat))])
        let program = Program(
            id: "test",
            name: "Test",
            goal: "Strength",
            level: "Advanced",
            line: "One week.",
            blocks: [Program.Block("Test", weeks: 1)],
            weekStart: .sunday,
            sessions: [session],
            mainLifts: [MainLift(squat, weeks: [.test])]
        )

        let plan = SessionPlan(of: [session], inWeek: 1, of: program, maxes: [squat.id: 400])

        #expect(SessionPlan.count(of: [session]) == "1 exercise")
        #expect(plan.sections.map(\.groups) == [[.rows([PlanRow(name: "Squat", amount: "Heavy single")])]])
    }

    /// Review focus: a session that lists no exercises (the mock's numbered ones) says nothing of them.
    @Test func aSessionWithNoExercisesHasNoCountAndNoLists() throws {
        let anchor = try Program.sample("anchor")

        let plan = SessionPlan(of: anchor.sessions(on: .monday), inWeek: 1, of: anchor, maxes: [:])

        #expect(SessionPlan.count(of: anchor.sessions(on: .monday)) == nil)
        #expect(plan.sections.isEmpty)
    }

    /// His conditioning finisher is the Post-workout list (Ben, 2026-11-30, issue 138): what to do as the row's
    /// name, how long at its right. A finisher that states no time has nothing at its right; nothing is estimated.
    @Test func bensFinisherIsThePostWorkoutList() throws {
        let monday = try pillars(.monday)
        let thursday = try pillars(.thursday)

        #expect(monday.sections.map(\.title) == ["Warm-up", "Exercises", "Post-workout"])
        #expect(monday.sections[2].note == nil)
        let finisher = PlanRow(name: "KB Swings, Row, or Assault Bike", amount: "5-8 min")
        #expect(monday.sections[2].groups == [.rows([finisher])])
        #expect(thursday.sections[2].groups == [.rows([PlanRow(name: "Row", amount: "")])])
        // The warm-up's minutes are the warm-up's alone.
        #expect(monday.sections[0].note == "about 13 min")
    }

    /// Two sessions planned on one day follow each other in every list. No program has such a day.
    @Test func twoSessionsOnOneDayFollowEachOther() throws {
        let pillars = try Program.sample("pillars")
        let both = pillars.sessions(on: .monday) + pillars.sessions(on: .friday)

        let plan = SessionPlan(of: both, inWeek: 3, of: pillars, maxes: [:])

        #expect(SessionPlan.count(of: both) == "11 exercises")
        #expect(plan.sections[0].note == "about 24 min")
        #expect(plan.sections[1].groups.count == 1)
        #expect(rows(of: plan.sections[1].groups[0]).count == 11)
    }

    /// A program of one block and one week, with `session` in it.
    private func oneWeek(_ session: Program.Session) -> Program {
        Program(
            id: "one-week",
            name: "One week",
            goal: "Hybrid",
            level: "Beginner",
            line: "One week.",
            blocks: [Program.Block("Base", weeks: 1)],
            weekStart: .sunday,
            sessions: [session]
        )
    }

    /// Review: a time is in seconds up to two minutes and in minutes from there; a superset done once is one
    /// round.
    @Test func timesTurnToMinutesAtTwoAndOneRoundIsSaidSo() {
        let hold = Exercise(id: "hold", name: "Hold")
        let carry = Exercise(id: "carry", name: "Carry")
        let session = Program.Session(
            "Odd",
            on: .monday,
            slots: [
                .single(.work(hold, [SetWork(sets: 2, .seconds(119))])),
                .single(.work(hold, [SetWork(sets: 2, .seconds(120))])),
                .single(.work(hold, [SetWork(sets: 1, .seconds(150))])),
                .superset([
                    .work(carry, [SetWork(sets: 1, .meters(40))]), .work(hold, [SetWork(sets: 1, .seconds(45))]),
                ]),
            ])

        let plan = SessionPlan(of: [session], inWeek: 1, of: oneWeek(session), maxes: [:])

        #expect(rows(of: plan.sections[0].groups[0]).map(\.amount) == ["2 × 119 sec", "2 × 2 min", "2 min 30 sec"])
        #expect(
            plan.sections[0].groups[1]
                == .superset(
                    rounds: "1 round",
                    rows: [PlanRow(name: "Carry", amount: "40 m"), PlanRow(name: "Hold", amount: "45 sec")]))
    }

    /// Review: a number that is no week's lays nothing out. No warm-up stands alone over no exercises.
    @Test(arguments: [0, 12])
    func aNumberThatIsNoWeeksLaysNothingOut(number: Int) throws {
        let pillars = try Program.sample("pillars")

        let plan = SessionPlan(of: pillars.sessions(on: .thursday), inWeek: number, of: pillars, maxes: [:])

        #expect(plan.sections.isEmpty)
    }

    /// A per-side exercise says so after its amount, and both sides are one set (Ben, 2026-12-01, 6c).
    @Test func aPerSideExerciseSaysSo() throws {
        let pillars = try #require(Program.builtIn.first { $0.id == "pillars" })
        let plan = SessionPlan(of: pillars.sessions(on: .thursday), inWeek: 1, of: pillars, maxes: [:])
        let rows = plan.sections.flatMap(\.groups).flatMap { group -> [PlanRow] in
            switch group {
            case .rows(let rows): rows
            case .superset(_, let rows): rows
            }
        }
        let split = try #require(rows.first { $0.name == "Bulgarian Split Squat" })
        #expect(split.amount == "3 × 8 per side")
    }
}
