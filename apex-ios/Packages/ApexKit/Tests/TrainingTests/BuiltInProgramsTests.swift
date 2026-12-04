import Core
import Testing
import Training

struct BuiltInProgramsTests {
    private let programs = Program.builtIn

    @Test func theyAreBensThreeInOrder() {
        #expect(programs.map(\.id) == ["functional-athlete", "pillars", "pillars-hypertrophy"])
        #expect(programs.map(\.name) == ["Functional Athlete", "Pillars", "Pillars Hypertrophy"])
    }

    /// The old app's focus, as `apex-rn/src/data/*.json` states it: the two Pillars programs only.
    @Test func theirFocusIsTheOldApps() {
        #expect(programs.map(\.focus) == [[], ["hips", "core", "back"], ["hips", "core", "back"]])
    }

    @Test func theirLengthsAreBensPrograms() {
        #expect(programs.map(\.weekCount) == [11, 11, 6])
        #expect(programs.map(\.daysAWeek) == [6, 6, 6])
    }

    /// Ben's week, as he runs it: Sunday opens it and Saturday is rest. Functional Athlete and the two Pillars
    /// programs differ on Tuesday only.
    @Test(arguments: [
        ("functional-athlete", "Run + Movement"), ("pillars", "Run + Hips"), ("pillars-hypertrophy", "Run + Hips"),
    ])
    func theirWeeksAreBensSessions(id: String, tuesday: String) throws {
        let program = try #require(programs.first { $0.id == id })

        let names = program.sessions.map(\.name)
        #expect(
            names == [
                "Athletic Power & Conditioning", "Upper Strength · Heavy Pull", tuesday, "Upper Power · Push/Explosive",
                "Lower Strength & Development", "Athletic Lower & Agility",
            ])
        let weekdays = program.sessions.map(\.weekday)
        #expect(weekdays == [.sunday, .monday, .tuesday, .wednesday, .thursday, .friday])
        #expect(program.trainingDays == Set(Weekday.allCases).subtracting([.saturday]))
        #expect(program.daysAWeek == 6)
        #expect(program.weekStart == .sunday)
    }

    @Test func twoSessionsOnOneDayAreOneTrainingDay() {
        let program = Program(
            id: "two-a-day",
            name: "Two a day",
            goal: "Hybrid",
            level: "Advanced",
            line: "Lift, then run.",
            blocks: [Program.Block("Base", weeks: 1)],
            weekStart: .sunday,
            sessions: [Program.Session("Lift", on: .monday), Program.Session("Run", on: .monday)]
        )

        #expect(program.daysAWeek == 1)
    }

    @Test func aDeloadIsAWeekInsideTheBlockBeforeIt() throws {
        let pillars = try #require(programs.first { $0.id == "pillars" })

        #expect(pillars.blocks.map(\.name) == ["Hypertrophy", "Strength", "Realization"])
        #expect(pillars.blocks.map(\.weeks.count) == [5, 5, 1])
        let deloadWeeks = pillars.blocks.flatMap(\.weeks).enumerated().filter(\.element.isDeload).map { $0.offset + 1 }
        #expect(deloadWeeks == [5, 10])
    }

    /// Ben's own, written by hand for each block (2026-11-30, issue 131): never made from the name.
    @Test func everyBlockOfBensProgramsStatesItsShortForm() {
        let shortForms = programs.map { $0.blocks.map(\.shortName) }

        #expect(shortForms == [["Hyp", "Str", "Rlz"], ["Hyp", "Str", "Rlz"], ["Hyp"]])
    }

    @Test func aBlockStatesNoShortFormUnlessItIsGivenOne() {
        #expect(Program.Block("Base", weeks: 4).shortName == nil)
        #expect(Program.Block("Hypertrophy", short: "Hyp", weeks: 5).shortName == "Hyp")
    }

    @Test func pillarsHypertrophyHasNoDeload() throws {
        let program = try #require(programs.first { $0.id == "pillars-hypertrophy" })

        #expect(program.blocks.map(\.name) == ["Hypertrophy"])
        #expect(program.blocks.flatMap(\.weeks).map(\.isDeload) == Array(repeating: false, count: 6))
    }

    @Test func everyCardFieldIsWrittenAndHasNoEmDash() {
        for program in programs {
            let texts =
                [program.name, program.goal, program.level, program.line] + program.blocks.map(\.name)
                + program.sessions.map(\.name)
            for text in texts {
                #expect(!text.isEmpty, "\(program.id)")
                #expect(!text.contains("—"), "\(program.id): \(text)")
            }
        }
    }

    @Test func everyProgramHasItsSixMainLiftsWithWorkForEveryWeek() {
        let lifts = programs.map { $0.mainLifts.map(\.lift.name) }
        let pillarsLifts = [
            "Back Squat", "Incline Bench Press", "Barbell Row", "Overhead Press", "Zercher Squat", "Romanian Deadlift",
        ]
        #expect(
            lifts == [
                ["Back Squat", "Bench Press", "Barbell Row", "Overhead Press", "Zercher Squat", "Romanian Deadlift"],
                pillarsLifts, pillarsLifts,
            ])
        for program in programs {
            for lift in program.mainLifts {
                #expect(lift.weeks.count == program.weekCount, "\(program.id): \(lift.lift.id)")
            }
        }
    }

    /// Functional Athlete and Pillars give every main lift the same work each week.
    @Test(arguments: ["functional-athlete", "pillars"])
    func functionalAthletesMainLiftsShareOneScheme(id: String) throws {
        let program = try #require(programs.first { $0.id == id })
        let scheme: [MainLift.Work] = [
            .sets(4, reps: 8, percent: 75), .sets(4, reps: 8, percent: 77), .sets(4, reps: 8, percent: 79),
            .sets(4, reps: 8, percent: 81), .sets(3, reps: 8, percent: 65),
            .sets(4, reps: 5, percent: 80), .sets(4, reps: 5, percent: 83), .sets(4, reps: 5, percent: 85),
            .sets(4, reps: 5, percent: 87), .sets(3, reps: 5, percent: 70),
            .sets(3, reps: 3, percent: 90),
        ]

        for lift in program.mainLifts {
            #expect(lift.weeks == scheme, "\(lift.lift.id)")
        }
    }

    /// Pillars Hypertrophy gives each lift its own percentages: 4×8 every week, weeks 5 and 6 repeating 3 and 4.
    @Test func pillarsHypertrophysMainLiftsEachHaveTheirOwnPercentages() throws {
        let program = try #require(programs.first { $0.id == "pillars-hypertrophy" })

        let percents = program.mainLifts.map { lift in
            lift.weeks.map { work -> Double? in
                guard case .sets(4, reps: 8, let percent) = work else { return nil }
                return percent
            }
        }
        #expect(
            percents == [
                [79, 81, 83, 84, 83, 84], [77, 79, 81, 83, 81, 83], [74, 76, 78, 80, 78, 80],
                [75, 77, 79, 81, 79, 81], [77, 79, 81, 83, 81, 83], [75, 77, 79, 81, 79, 81],
            ])
    }

    /// An est. 1RM is kept by the lift's id, so a lift two programs share is one lift.
    @Test func aLiftTwoProgramsShareHasOneID() {
        let ids = programs.map { Set($0.mainLifts.map(\.lift.id)) }

        #expect(ids[1] == ids[2])
        #expect(ids[0].intersection(ids[1]).count == 5)
        #expect(Set(programs.flatMap(\.mainLifts).map(\.lift)).count == 7)
        #expect(programs[0].mainLifts.first?.lift.id == "back-squat")
    }

    @Test func aBlockStatesItsAccessoriesAndItsRPECap() {
        #expect(programs.map(\.accessoryCount) == [15, 17, 18])
        for program in programs {
            let schemes = program.blocks.map(\.accessories)
            #expect(schemes == Array(repeating: "3×8–15", count: program.blocks.count), "\(program.id)")
        }
        #expect(programs[1].blocks.map(\.rpeCap) == [8, 8, nil])
        #expect(programs[2].blocks.map(\.rpeCap) == [8])
    }

    @Test func aBlocksWeeksAreNumberedThroughTheProgram() throws {
        let pillars = try #require(programs.first { $0.id == "pillars" })

        #expect(pillars.blocks.indices.map(pillars.weeks(ofBlock:)) == [1...5, 6...10, 11...11])
    }

    @Test func aWeekdayHasItsSessionsInTheOrderWritten() throws {
        let pillars = try #require(Program.builtIn.first { $0.id == "pillars" })

        #expect(pillars.sessions(on: .tuesday).map(\.name) == ["Run + Hips"])
        #expect(pillars.sessions(on: .saturday).isEmpty)
    }

    @Test func aWeekIsInOneBlock() throws {
        let pillars = try #require(Program.builtIn.first { $0.id == "pillars" })

        #expect([1, 5, 6, 10, 11].map(pillars.blockIndex(ofWeek:)) == [0, 0, 1, 1, 2])
        #expect(pillars.blockIndex(ofWeek: 0) == nil)
        #expect(pillars.blockIndex(ofWeek: 12) == nil)
    }

    @Test func aBlockBuiltByCountEndsInItsDeload() {
        #expect(Program.Block("Base", weeks: 4, deloadLast: true).weeks.map(\.isDeload) == [false, false, false, true])
        #expect(Program.Block("Test", weeks: 1).weeks.map(\.isDeload) == [false])
    }

    /// Every program's main lifts, each once: what the carried-over est. 1RMs and `-Maxes` are kept for.
    @Test func theMainLiftsOfProgramsAreEachLiftOnce() {
        #expect(
            Program.mainLiftIDs(of: Program.builtIn) == [
                "back-squat", "bench-press", "incline-bench-press", "barbell-row", "overhead-press", "zercher-squat",
                "romanian-deadlift",
            ])
    }
}
