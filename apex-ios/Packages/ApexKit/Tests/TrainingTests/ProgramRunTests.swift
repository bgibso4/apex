import Core
import Testing
import Training

struct ProgramRunTests {
    /// Eleven weeks from Monday 2026-08-03: the last day is Sunday 2026-10-18.
    private let program = Program(
        id: "eleven",
        name: "Eleven",
        goal: "Strength",
        level: "Intermediate",
        line: "Eleven weeks.",
        blocks: [.init("Only", weeks: 11)],
        weekStart: .sunday,
        sessions: []
    )

    @Test(arguments: [
        ("2026-08-03", 1), ("2026-08-09", 1), ("2026-08-10", 2), ("2026-08-20", 3), ("2026-10-18", 11),
    ])
    func aDayInsideTheRunHasItsWeek(iso: String, week: Int) throws {
        let found = try run().week(on: try day(iso), of: program)

        #expect(found == week)
    }

    @Test(arguments: ["2026-08-02", "2026-10-19", "2025-01-01", "2030-01-01"])
    func aDayOutsideTheRunHasNoWeek(iso: String) throws {
        let found = try run().week(on: try day(iso), of: program)

        #expect(found == nil)
    }

    @Test func aWeekOpensSevenDaysAfterTheOneBeforeIt() throws {
        #expect(try run().firstDay(ofWeek: 1, of: program) == day("2026-08-03"))
        #expect(try run().firstDay(ofWeek: 3, of: program) == day("2026-08-17"))
        #expect(try run().firstDay(ofWeek: 11, of: program) == day("2026-10-12"))
    }

    @Test func aWeekEndsTheDayBeforeTheNextOpens() throws {
        #expect(try run().lastDay(ofWeek: 1, of: program) == day("2026-08-09"))
        #expect(try run().lastDay(ofWeek: 5, of: program) == day("2026-09-06"))
    }

    @Test func theRunEndsOnTheLastDayOfItsLastWeek() throws {
        #expect(try run().lastDay(of: program) == day("2026-10-18"))
        #expect(try run().lastDay(of: program) == run().lastDay(ofWeek: 11, of: program))
    }

    /// Review focus: a run started in the middle of its program's week. The week is the seven days from the day
    /// the run started, and each session sits on its own weekday inside them, so the list is in date order and
    /// opens on the start day, not on the day the program's week opens on.
    @Test func aWeeksSessionsAreOnTheirWeekdaysInsideItInDateOrder() throws {
        let sixDays = program(
            sessions: [
                .init("One", on: .sunday), .init("Two", on: .monday), .init("Three", on: .tuesday),
                .init("Four", on: .wednesday), .init("Five", on: .thursday), .init("Six", on: .friday),
            ])
        let wednesday = ProgramRun(programID: sixDays.id, startedOn: try day("2026-08-05"))

        let first = wednesday.sessions(inWeek: 1, of: sixDays)
        #expect(first.map(\.session.name) == ["Four", "Five", "Six", "One", "Two", "Three"])
        #expect(
            first.map(\.day?.iso) == [
                "2026-08-05", "2026-08-06", "2026-08-07", "2026-08-09", "2026-08-10", "2026-08-11",
            ])

        let second = wednesday.sessions(inWeek: 2, of: sixDays)
        #expect(second.first?.day?.iso == "2026-08-12")
        #expect(second.last?.day?.iso == "2026-08-18")
    }

    @Test func aRunStartedOnItsProgramsFirstDayListsTheWeekAsWritten() throws {
        let twoDays = program(sessions: [.init("One", on: .sunday), .init("Two", on: .thursday)])
        let sunday = ProgramRun(programID: twoDays.id, startedOn: try day("2026-08-02"))

        #expect(sunday.sessions(inWeek: 3, of: twoDays).map(\.day?.iso) == ["2026-08-16", "2026-08-20"])
    }

    @Test func twoSessionsOnOneDayKeepTheOrderTheyAreWrittenIn() throws {
        let twice = program(
            sessions: [.init("Evening", on: .friday), .init("Lift", on: .monday), .init("Morning", on: .friday)])

        let week = try ProgramRun(programID: twice.id, startedOn: day("2026-08-03")).sessions(inWeek: 1, of: twice)

        #expect(week.map(\.session.name) == ["Lift", "Evening", "Morning"])
        #expect(week.map(\.day?.iso) == ["2026-08-03", "2026-08-07", "2026-08-07"])
    }

    @Test func aProgramWithNoSessionsHasNoneInAWeek() throws {
        #expect(try run().sessions(inWeek: 1, of: program).isEmpty)
    }

    /// A number that is no week's has no day and no sessions; the one after the last opens the day after the run.
    @Test func aWeekTheProgramDoesNotHaveHasNoDays() throws {
        #expect(try run().firstDay(ofWeek: 0, of: program) == nil)
        #expect(try run().firstDay(ofWeek: 12, of: program) == day("2026-10-19"))
        #expect(try run().firstDay(ofWeek: 13, of: program) == nil)
        #expect(try run().lastDay(ofWeek: 12, of: program) == nil)
        #expect(try run().sessions(inWeek: 0, of: program).isEmpty)
        #expect(try run().sessions(inWeek: 12, of: program).isEmpty)
    }

    /// Every session of the run in one list, in order, each on the day its week puts it: what a screen that shows
    /// days and not weeks (Home) reads.
    @Test func everySessionOfTheRunIsListedWithItsDay() throws {
        let fiveDays = program(sessions: Self.fiveDays, weeks: 11)
        let run = ProgramRun(programID: fiveDays.id, startedOn: try day("2026-08-03"))

        let sessions = run.sessions(of: fiveDays)

        #expect(sessions.count == 55)
        #expect(sessions.first?.day?.iso == "2026-08-03")
        #expect(sessions.last?.day?.iso == "2026-10-17")
        #expect(sessions == (1...11).flatMap { run.sessions(inWeek: $0, of: fiveDays) })
    }

    /// Paused and not resumed: what the pause holds has no day in that list either, and what is behind it keeps its
    /// own.
    @Test func aPausedRunsSessionsPastThePauseHaveNoDay() throws {
        let fiveDays = program(sessions: Self.fiveDays, weeks: 11)
        let paused = ProgramPause(pausedOn: try day("2026-08-20"), resumedOn: nil)
        let run = ProgramRun(programID: fiveDays.id, startedOn: try day("2026-08-03"), pauses: [paused])

        let days = run.sessions(of: fiveDays).map(\.day?.iso)

        #expect(days.prefix(12).last == "2026-08-18")
        #expect(days.dropFirst(12).allSatisfy { $0 == nil })
        #expect(days.count == 55)
    }

    /// A chosen week start moves the days in that list as it moves the weeks.
    @Test func aChosenWeekStartMovesTheListedDays() throws {
        let fiveDays = program(sessions: Self.fiveDays, weeks: 11)
        let run = ProgramRun(programID: fiveDays.id, startedOn: try day("2026-08-03"))
            .choosing(.wednesday, on: try day("2026-08-20"))

        let fourth = run.sessions(of: fiveDays).dropFirst(15).first

        #expect(fourth?.day?.iso == "2026-08-26")
        #expect(fourth?.day == run.firstDay(ofWeek: 4, of: fiveDays))
    }

    private static let fiveDays: [Program.Session] = [
        .init("One", on: .monday), .init("Two", on: .tuesday), .init("Three", on: .thursday),
        .init("Four", on: .friday), .init("Five", on: .saturday),
    ]

    private func program(sessions: [Program.Session], weeks: Int = 4) -> Program {
        Program(
            id: "sessions",
            name: "Sessions",
            goal: "Strength",
            level: "Intermediate",
            line: "A week of sessions.",
            blocks: [.init("Only", weeks: weeks)],
            weekStart: .sunday,
            sessions: sessions
        )
    }

    private func run() throws -> ProgramRun {
        ProgramRun(programID: program.id, startedOn: try day("2026-08-03"))
    }

    private func day(_ iso: String) throws -> Day {
        try #require(Day(iso: iso))
    }
}
