import Core
import Testing
import Training

/// The sessions of Ben's three programs, as his definitions write them (`apex-rn/src/data/*.json`). The whole of
/// it was compared with those files by script when it was written; these pin its shape and a sample of each kind.
struct BuiltInSessionsTests {
    private let programs = Program.builtIn

    private func program(_ id: String) throws -> Program {
        try #require(programs.first { $0.id == id })
    }

    /// The exercises week `number` asks on `weekday`, each as "name sets×amount".
    private func week(_ number: Int, of program: Program, on weekday: Weekday) throws -> [String] {
        let session = try #require(program.sessions(on: weekday).first)
        return program.planned(session, inWeek: number).flatMap(\.members).map { planned in
            let amount =
                switch planned.amount {
                case .reps(let reps): "\(reps)"
                case .seconds(let seconds): "\(seconds)s"
                case .toFailure: "failure"
                case .meters(let meters): "\(meters)m"
                case .round: "round"
                }
            return "\(planned.exercise.name) \(planned.sets)×\(amount)"
        }
    }

    @Test func everySessionHasAWarmUpAndItsExercises() {
        for program in programs {
            for session in program.sessions {
                #expect(session.warmUp.count >= 2, "\(program.id) \(session.name)")
                #expect(session.exercises.count >= 3, "\(program.id) \(session.name)")
                // The warm-up's "N min" is the sum of its minutes: every warm-up protocol states some.
                #expect(session.warmUp.allSatisfy { $0.minutes != nil }, "\(program.id) \(session.name)")
            }
        }
        #expect(
            programs.map { $0.sessions.map(\.exercises.count) } == [
                [6, 7, 3, 9, 5, 6], [8, 8, 5, 9, 6, 7], [8, 8, 5, 9, 7, 7],
            ])
    }

    /// His conditioning finisher is a session's post-workout protocol (Ben, 2026-11-30, issue 138): what to do as
    /// its name, how long at its right, in his definitions' words. A day whose notes say "no finisher" has none.
    @Test func theConditioningFinisherIsThePostWorkoutProtocol() throws {
        /// Sunday to Friday, each session's post-workout as name, detail and minutes.
        func finishers(_ id: String) throws -> [[[String]]] {
            try program(id).sessions.map { session in
                session.postWorkout.map { [$0.name, $0.detail ?? "", $0.minutes.map(String.init) ?? ""] }
            }
        }
        let swings = [["KB Swings, Row, or Assault Bike", "5-8 min", ""]]
        let rope = [["Jump Rope, Assault Bike, or Row", "5-8 min", ""]]
        let row = [["Row", "", ""]]
        let bike = [["Assault Bike, Row, or Speed Rope", "5-8 min", ""]]

        // Pillars' Sunday: "The circuit IS the conditioning, no finisher."
        #expect(try finishers("pillars") == [[], swings, [], rope, row, []])
        #expect(try finishers("pillars-hypertrophy") == [[], swings, [], rope, row, []])
        #expect(try finishers("functional-athlete") == [bike, swings, [], rope, row, []])
    }

    /// Every exercise has work in every week of its program: no week of any session comes out short.
    @Test func everyExerciseHasWorkForEveryWeek() {
        for program in programs {
            for session in program.sessions {
                for number in 1...program.weekCount {
                    let planned = program.planned(session, inWeek: number).flatMap(\.members)
                    #expect(planned.count == session.exercises.count, "\(program.id) \(session.name) week \(number)")
                    #expect(planned.allSatisfy { $0.sets > 0 && $0.amount != nil })
                }
            }
        }
    }

    /// An id is what the database will keep of an exercise: lowercase letters, digits and hyphens, one name each.
    @Test func everyExerciseHasOneIDOfTheKeptShape() {
        let exercises = Set(programs.flatMap(\.sessions).flatMap(\.exercises).map(\.exercise))

        #expect(exercises.count == 46)
        #expect(Set(exercises.map(\.id)).count == exercises.count)
        #expect(Set(exercises.map(\.name)).count == exercises.count)
        for exercise in exercises {
            #expect(exercise.id.wholeMatch(of: /[a-z0-9]+(-[a-z0-9]+)*/) != nil, "\(exercise.id)")
        }
    }

    /// A main lift is trained in one session, and a session names no main lift its program does not have.
    @Test func everyMainLiftIsInOneSession() {
        for program in programs {
            let inSessions = program.sessions.flatMap(\.exercises).filter { $0.plan == .mainLift }.map(\.exercise)
            #expect(inSessions.count == program.mainLifts.count)
            #expect(Set(inSessions) == Set(program.mainLifts.map(\.lift)))
        }
    }

    @Test func pillarsMondayIsHisEightWithTheTricepsAsASuperset() throws {
        let pillars = try program("pillars")
        let monday = try #require(pillars.sessions(on: .monday).first)

        #expect(monday.warmUp.map(\.name) == ["Jump Rope", "Abbreviated Ankle Protocol", "Dynamic Warmup"])
        #expect(
            try week(1, of: pillars, on: .monday) == [
                "Weighted Pull-up 3×8", "Incline Bench Press 4×8", "Barbell Row 4×8", "Dip 3×8", "Face Pull 3×15",
                "Tricep Pushdown 3×8", "Overhead Tricep Extension (Cable) 3×8", "Core Circuit 3×round",
            ])
        guard case .superset(let triceps) = monday.slots[5] else {
            Issue.record("Monday's sixth slot is not a superset: \(monday.slots[5])")
            return
        }
        #expect(triceps.map(\.exercise) == [.tricepPushdown, .overheadTricepExtension])
    }

    /// A deload drops a set from an accessory and takes its cap away; a main lift follows its own weeks.
    @Test func aDeloadDropsASetAndStatesNoCap() throws {
        let pillars = try program("pillars")
        let monday = try #require(pillars.sessions(on: .monday).first)

        let working = pillars.planned(monday, inWeek: 4).flatMap(\.members)
        let deload = pillars.planned(monday, inWeek: 5).flatMap(\.members)
        let realization = pillars.planned(monday, inWeek: 11).flatMap(\.members)

        #expect(working[0] == PlannedExercise(exercise: .weightedPullUp, sets: 3, amount: .reps(8), rpeCap: 8))
        #expect(deload[0] == PlannedExercise(exercise: .weightedPullUp, sets: 2, amount: .reps(8)))
        // Realization states no cap for its accessories either.
        #expect(realization[0] == PlannedExercise(exercise: .weightedPullUp, sets: 3, amount: .reps(8)))
        #expect(
            working[1]
                == PlannedExercise(exercise: .inclineBenchPress, sets: 4, amount: .reps(8), percent: 81, rpeCap: 8))
        #expect(
            deload[1]
                == PlannedExercise(exercise: .inclineBenchPress, sets: 3, amount: .reps(8), percent: 65, rpeCap: 5))
        #expect(
            realization[1]
                == PlannedExercise(exercise: .inclineBenchPress, sets: 3, amount: .reps(3), percent: 90, rpeCap: 9))
        // The core circuit is three in every week, deloads included.
        #expect(deload[7].sets == 3)
    }

    /// The RPE a main lift aims at, week by week: the top of each range his definitions state.
    @Test func theMainLiftsAimAtTheWeeksRPE() {
        let caps = programs.map { $0.blocks.flatMap(\.weeks).map(\.mainLiftRPE) }

        #expect(caps[0] == [7, 7, 8, 8, 5, 7, 8, 8, 9, 5, 9])
        #expect(caps[1] == caps[0])
        #expect(caps[2] == [7, 7, 8, 8, 8, 8])
    }

    @Test func sundaysCircuitGrowsThroughTheProgram() throws {
        let pillars = try program("pillars")
        let sunday = try #require(pillars.sessions(on: .sunday).first)

        let rounds = (1...11).map { number in
            pillars.planned(sunday, inWeek: number).flatMap(\.members).first { $0.exercise == .sprints }?.sets
        }
        #expect(rounds == [3, 3, 4, 4, 2, 4, 4, 5, 5, 3, 6])
        #expect(
            try week(1, of: pillars, on: .sunday) == [
                "Back Squat 4×8", "Trap Bar Squat to Box Jump 4×3", "SkiErg Intervals 3×250m", "Farmer's Carry 3×60m",
                "Kettlebell Swing (Heavy) 3×10", "Sprints 3×80m", "Lying Leg Curl 3×15", "Core Circuit 3×round",
            ])
    }

    @Test func tuesdaysRunGrowsAndEasesInADeload() throws {
        let pillars = try program("pillars")
        let tuesday = try #require(pillars.sessions(on: .tuesday).first)

        let seconds = (1...11).map { number in
            pillars.planned(tuesday, inWeek: number).first?.members.first?.amount
        }
        let minutes = [15, 15, 18, 20, 12, 20, 22, 22, 25, 12, 25]
        #expect(seconds == minutes.map { .seconds($0 * 60) })
        #expect(
            try week(1, of: pillars, on: .tuesday) == [
                "Easy Run 1×900s", "Copenhagen Plank 3×60s", "Step-Out Squat 3×8",
                "90/90 Hip Internal Rotation Lift-off 2×8",
                "Hip Mobility Flow 1×390s",
            ])
    }

    /// Where the two Pillars programs differ: six weeks with no deload, and a hip flexor curl on Thursday.
    @Test func pillarsHypertrophyIsPillarsWithNoDeloadAndOneMore() throws {
        let hypertrophy = try program("pillars-hypertrophy")

        #expect(
            try week(6, of: hypertrophy, on: .thursday) == [
                "Zercher Squat 4×8", "Hip Thrust 3×12", "Hip Flexor Curl 3×10", "Bulgarian Split Squat 3×8",
                "Romanian Deadlift 4×8", "Close-Stance Squat (Smith Machine) 3×8", "Standing Calf Raise 3×12",
            ])
        #expect(try week(5, of: hypertrophy, on: .friday).first == "One-Foot Lateral Box Jump 4×3")
        #expect(try week(5, of: try program("pillars"), on: .friday).first == "One-Foot Lateral Box Jump 3×2")
    }

    /// Functional Athlete's own: a shorter circuit carried 40 m, and the one exercise whose weeks follow no shape.
    @Test func functionalAthleteHasItsOwnWednesdayAndCircuit() throws {
        let athlete = try program("functional-athlete")

        #expect(
            try week(11, of: athlete, on: .sunday) == [
                "Back Squat 3×3", "Trap Bar Squat to Box Jump 4×3", "SkiErg Intervals 6×250m", "Farmer's Carry 6×40m",
                "Kettlebell Swing (Heavy) 6×10", "Lying Leg Curl 3×15",
            ])
        let pulls = try (1...11).map { try week($0, of: athlete, on: .wednesday).first }
        #expect(
            pulls.map { $0?.replacing("Hang High Pull (Dumbbell) ", with: "") } == [
                "4×4", "4×4", "4×4", "4×4", "3×3", "4×3", "4×3", "4×3", "4×3", "3×3", "3×3",
            ])
        #expect(
            try week(5, of: athlete, on: .wednesday) == [
                "Hang High Pull (Dumbbell) 3×3", "Overhead Press 3×8", "Incline Bench Press (Dumbbell) 2×8",
                "Lateral Raise (Dumbbell) 2×10",
                "Tricep Pushdown 2×8", "Overhead Tricep Extension (Cable) 2×8", "Plyo Push-up 2×3",
                "Lat Pulldown (Cable) 2×8",
                "Core Circuit 3×round",
            ])
        let tuesday = try #require(athlete.sessions(on: .tuesday).first)
        #expect(tuesday.warmUp.map(\.name) == ["Jump Rope", "Full Ankle + Mobility"])
    }
}
