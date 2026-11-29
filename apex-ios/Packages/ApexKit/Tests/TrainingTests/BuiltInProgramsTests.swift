import Core
import Testing
import Training

struct BuiltInProgramsTests {
    private let programs = Program.builtIn

    @Test func theyAreBensThreeInOrder() {
        #expect(programs.map(\.id) == ["functional-athlete", "pillars", "pillars-hypertrophy"])
        #expect(programs.map(\.name) == ["Functional Athlete", "Pillars", "Pillars Hypertrophy"])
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
    }

    @Test func twoSessionsOnOneDayAreOneTrainingDay() {
        let program = Program(
            id: "two-a-day",
            name: "Two a day",
            goal: "Hybrid",
            level: "Advanced",
            line: "Lift, then run.",
            blocks: [Program.Block("Base", weeks: 1)],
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

    @Test func aBlockBuiltByCountEndsInItsDeload() {
        #expect(Program.Block("Base", weeks: 4, deloadLast: true).weeks.map(\.isDeload) == [false, false, false, true])
        #expect(Program.Block("Test", weeks: 1).weeks.map(\.isDeload) == [false])
    }
}
