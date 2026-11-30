import Core
import Testing
import Training

/// Where a run's weeks and sessions land once the day its week opens on has been chosen. The rule is turn 21's of
/// overview-decisions and the README's: only the day the week starts changes, it starts next week, and this week
/// stays as it is. The run is the overview demo's: Pillars from Monday 2026-08-03, in week 3 on Thursday the 20th.
struct ChangedWeekTests {
    /// The demo's own days: "Starts next week, Wed Aug 26", and so for every day of the week.
    @Test(arguments: [
        (Weekday.monday, "2026-08-24"), (.tuesday, "2026-08-25"), (.wednesday, "2026-08-26"),
        (.thursday, "2026-08-27"), (.friday, "2026-08-28"), (.saturday, "2026-08-29"), (.sunday, "2026-08-30"),
    ])
    func theNextWeekOpensOnTheFirstSuchDayOnOrAfterTheDayItWouldHave(weekday: Weekday, opens: String) throws {
        let run = try run(choices: [(weekday, "2026-08-20")])

        #expect(run.firstDay(ofWeek: 4, of: Self.fiveDays)?.iso == opens)
    }

    @Test func theWeekInProgressStaysAndEverySessionAfterItKeepsItsPlace() throws {
        let run = try run(choices: [(.wednesday, "2026-08-20")])

        #expect(run.firstDay(ofWeek: 3, of: Self.fiveDays)?.iso == "2026-08-17")
        #expect(
            days(run.sessions(inWeek: 3, of: Self.fiveDays)) == [
                "2026-08-17", "2026-08-18", "2026-08-20", "2026-08-21", "2026-08-22",
            ])
        // Monday's session opens the week on Wednesday, and the others follow as far behind it as they were.
        #expect(run.sessions(inWeek: 4, of: Self.fiveDays).map(\.session.name).first == "Monday")
        #expect(
            days(run.sessions(inWeek: 4, of: Self.fiveDays)) == [
                "2026-08-26", "2026-08-27", "2026-08-29", "2026-08-30", "2026-08-31",
            ])
        #expect(run.firstDay(ofWeek: 5, of: Self.fiveDays)?.iso == "2026-09-02")
        // Two days later than Sunday 2026-10-18.
        #expect(run.lastDay(of: Self.fiveDays)?.iso == "2026-10-20")
    }

    @Test func theWeekInProgressLastsUntilTheNextOneOpens() throws {
        let run = try run(choices: [(.wednesday, "2026-08-20")])

        #expect(run.lastDay(ofWeek: 3, of: Self.fiveDays)?.iso == "2026-08-25")
        #expect(try run.week(on: day("2026-08-24"), of: Self.fiveDays) == 3)
        #expect(try run.week(on: day("2026-08-25"), of: Self.fiveDays) == 3)
        #expect(try run.week(on: day("2026-08-26"), of: Self.fiveDays) == 4)
    }

    @Test func theDayTheWeekAlreadyOpensOnMovesNothing() throws {
        let run = try run(choices: [(.monday, "2026-08-20")])

        #expect(try everyDay(of: run) == everyDay(of: self.run()))
        #expect(try run.lastDay(of: Self.fiveDays) == self.run().lastDay(of: Self.fiveDays))
    }

    @Test func choicesMadeInDifferentWeeksAddUp() throws {
        // Week 5 opens on Wednesday 2026-09-02; chosen again during it, week 6 moves on from Wednesday the 9th.
        let run = try run(choices: [(.wednesday, "2026-08-20"), (.friday, "2026-09-03")])

        #expect(run.firstDay(ofWeek: 5, of: Self.fiveDays)?.iso == "2026-09-02")
        #expect(run.firstDay(ofWeek: 6, of: Self.fiveDays)?.iso == "2026-09-11")
        #expect(run.lastDay(of: Self.fiveDays)?.iso == "2026-10-22")
    }

    /// Review focus: "starts next week" is about the week to come, so the last choice made before it opens is the
    /// one that counts, the same day or a later one.
    @Test(arguments: ["2026-08-20", "2026-08-21"])
    func aChoiceMadeAgainInTheSameWeekReplacesTheOneBefore(again: String) throws {
        let run = try run(choices: [(.wednesday, "2026-08-20"), (.tuesday, again)])

        #expect(run.firstDay(ofWeek: 4, of: Self.fiveDays)?.iso == "2026-08-25")
        #expect(try everyDay(of: run) == everyDay(of: self.run(choices: [(.tuesday, "2026-08-20")])))
    }

    @Test func theOldDayChosenAgainPutsTheWeekBack() throws {
        let run = try run(choices: [(.wednesday, "2026-08-20"), (.monday, "2026-08-21")])

        #expect(try everyDay(of: run) == everyDay(of: self.run()))
        #expect(run.lastDay(of: Self.fiveDays)?.iso == "2026-10-18")
    }

    /// Review focus: chosen again inside the days a first choice added to the week, when the day the next week
    /// would have opened has passed. No week opens on or before the day of the choice.
    @Test(arguments: [
        (Weekday.monday, "2026-08-31"), (.tuesday, "2026-08-25"), (.wednesday, "2026-08-26"),
    ])
    func noWeekOpensOnOrBeforeTheDayItWasChosen(weekday: Weekday, opens: String) throws {
        let run = try run(choices: [(.wednesday, "2026-08-20"), (weekday, "2026-08-24")])

        #expect(run.firstDay(ofWeek: 4, of: Self.fiveDays)?.iso == opens)
        #expect(try run.week(on: day("2026-08-24"), of: Self.fiveDays) == 3)
    }

    /// Review: the last choice counts however far the ones before it moved the week. Chosen a third time in the
    /// days the first two added, the next week is still counted from Monday the 24th, where it would have opened.
    @Test func aThirdChoiceInTheSameWeekStillReplacesTheOthers() throws {
        let run = try run(choices: [(.wednesday, "2026-08-20"), (.monday, "2026-08-24"), (.thursday, "2026-08-25")])

        #expect(run.firstDay(ofWeek: 4, of: Self.fiveDays)?.iso == "2026-08-27")
        #expect(run.firstDay(ofWeek: 5, of: Self.fiveDays)?.iso == "2026-09-03")
    }

    /// Review: what a screen shows before Save adds the choice to the run's, where storage changes that day's row
    /// in place. Both must give the same weeks, on a day that already has a choice too.
    @Test func aChoiceAddedToADayThatHasOneGivesTheWeeksOfThatChoiceAlone() throws {
        let stored = try run(choices: [(.wednesday, "2026-08-20"), (.monday, "2026-08-25")])
        let replaced = try run(choices: [(.wednesday, "2026-08-20"), (.thursday, "2026-08-25")])

        let shown = try stored.choosing(.thursday, on: day("2026-08-25"))

        #expect(everyDay(of: shown) == everyDay(of: replaced))
        #expect(shown.firstDay(ofWeek: 4, of: Self.fiveDays)?.iso == "2026-08-27")
        #expect(shown.lastDay(of: Self.fiveDays) == replaced.lastDay(of: Self.fiveDays))
    }

    /// The run's last week is Monday 2026-10-12 to Sunday the 18th.
    @Test(arguments: ["2026-10-14", "2026-10-18", "2026-10-25"])
    func withNoWeekAfterTheOneInProgressNothingMoves(chosen: String) throws {
        let run = try run(choices: [(.wednesday, chosen)])

        #expect(try everyDay(of: run) == everyDay(of: self.run()))
        #expect(run.lastDay(of: Self.fiveDays)?.iso == "2026-10-18")
    }

    @Test func chosenBeforeTheRunsFirstDayTheFirstWeekStays() throws {
        let run = try run(choices: [(.wednesday, "2026-08-01")])

        #expect(run.firstDay(ofWeek: 1, of: Self.fiveDays)?.iso == "2026-08-03")
        #expect(run.firstDay(ofWeek: 2, of: Self.fiveDays)?.iso == "2026-08-12")
    }

    // MARK: With pauses

    /// The pause finds the weeks where the choice left them: paused on Thursday the 27th, in the week that opened
    /// on Wednesday, and back the Tuesday after.
    @Test func aPauseAfterAChoiceMovesTheChangedWeeks() throws {
        let run = try run(choices: [(.wednesday, "2026-08-20")], pauses: [("2026-08-27", "2026-09-01")])

        #expect(
            days(run.sessions(inWeek: 4, of: Self.fiveDays)) == [
                "2026-08-26", "2026-09-03", "2026-09-05", "2026-09-06", "2026-09-07",
            ])
        #expect(run.firstDay(ofWeek: 5, of: Self.fiveDays)?.iso == "2026-09-09")
    }

    /// Review focus: the week in progress on the day of a choice is the one the pauses before it left. Paused for
    /// five days in week 3, the run is still in week 3 on Wednesday the 26th, where the days it started on alone
    /// would say week 4.
    @Test func aChoiceAfterAResumeLeavesTheWeekThePauseMadeLong() throws {
        let run = try run(choices: [(.wednesday, "2026-08-26")], pauses: [("2026-08-20", "2026-08-25")])

        #expect(
            days(run.sessions(inWeek: 3, of: Self.fiveDays)) == [
                "2026-08-17", "2026-08-18", "2026-08-27", "2026-08-28", "2026-08-29",
            ])
        // Monday the 31st, where the pause left it, becomes Wednesday.
        #expect(run.firstDay(ofWeek: 4, of: Self.fiveDays)?.iso == "2026-09-02")
        #expect(days(run.sessions(inWeek: 4, of: Self.fiveDays)).first == "2026-09-02")
    }

    /// Chosen while paused, with the session left off in the week of the pause: that week stays as the pause
    /// leaves it, and the weeks after it open on the day chosen.
    @Test func aChoiceMadeWhilePausedCountsFromTheWeekOfThePause() throws {
        let run = try run(choices: [(.wednesday, "2026-08-22")], pauses: [("2026-08-20", "2026-08-25")])

        #expect(
            days(run.sessions(inWeek: 3, of: Self.fiveDays)) == [
                "2026-08-17", "2026-08-18", "2026-08-27", "2026-08-28", "2026-08-29",
            ])
        #expect(run.firstDay(ofWeek: 4, of: Self.fiveDays)?.iso == "2026-09-02")
    }

    /// Review focus: paused on Sunday the 23rd with the week's sessions behind him, so the session left off is the
    /// next week's first. Chosen while paused, it comes back on its new weekday the first time that comes round on
    /// or after the resume (Tuesday 2026-09-01), not a week after the Monday it used to be on.
    @Test func aSessionLeftOffInALaterWeekComesBackOnTheDayChosen() throws {
        let run = try run(choices: [(.wednesday, "2026-08-30")], pauses: [("2026-08-23", "2026-09-01")])

        #expect(run.firstDay(ofWeek: 4, of: Self.fiveDays)?.iso == "2026-09-02")
        #expect(
            days(run.sessions(inWeek: 4, of: Self.fiveDays)) == [
                "2026-09-02", "2026-09-03", "2026-09-05", "2026-09-06", "2026-09-07",
            ])
    }

    /// Review: chosen on the day of the resume, the choice comes after it. Paused on Sunday the 23rd and back on
    /// Monday the 31st, the run is in week 4 with a session that day, and that week stays.
    @Test func aChoiceOnTheDayOfTheResumeLeavesTheWeekHeCameBackTo() throws {
        let run = try run(choices: [(.wednesday, "2026-08-31")], pauses: [("2026-08-23", "2026-08-31")])

        #expect(try run.week(on: day("2026-08-31"), of: Self.fiveDays) == 4)
        #expect(
            days(run.sessions(inWeek: 4, of: Self.fiveDays)) == [
                "2026-08-31", "2026-09-01", "2026-09-03", "2026-09-04", "2026-09-05",
            ])
        #expect(run.firstDay(ofWeek: 5, of: Self.fiveDays)?.iso == "2026-09-09")
    }

    /// And on the day of the pause it counts from that day, whichever came first: nothing has progressed.
    @Test func aChoiceOnTheDayOfThePauseCountsFromThatDay() throws {
        let run = try run(choices: [(.wednesday, "2026-08-20")], pauses: [("2026-08-20", "2026-08-25")])

        #expect(
            days(run.sessions(inWeek: 3, of: Self.fiveDays)) == [
                "2026-08-17", "2026-08-18", "2026-08-27", "2026-08-28", "2026-08-29",
            ])
        #expect(run.firstDay(ofWeek: 4, of: Self.fiveDays)?.iso == "2026-09-02")
    }

    @Test func chosenWhileStillPausedNothingPastThePauseHasADay() throws {
        let run = try run(choices: [(.wednesday, "2026-08-22")], pauses: [("2026-08-20", nil)])

        #expect(days(run.sessions(inWeek: 3, of: Self.fiveDays)) == ["2026-08-17", "2026-08-18", nil, nil, nil])
        #expect(run.firstDay(ofWeek: 4, of: Self.fiveDays) == nil)
        #expect(try run.week(on: day("2026-09-15"), of: Self.fiveDays) == 3)
        #expect(run.leftOff(of: Self.fiveDays)?.name == "Thursday")
        #expect(run.weekOpens == .wednesday)
    }

    // MARK: The week as a screen lists it

    @Test func untilADayIsChosenTheWeekIsListedFromTheProgramsDay() throws {
        let week = try run().week(of: Self.fiveDays)

        #expect(week.map(\.weekday) == Weekday.sunday.week)
        #expect(
            week.map { $0.sessions.map(\.name) } == [
                [], ["Monday"], ["Tuesday"], [], ["Thursday"], ["Friday"], ["Saturday"],
            ])
        #expect(try run().weekOpens == .monday)
    }

    @Test func onceADayIsChosenTheWeekIsListedFromItWithEverySessionInItsPlace() throws {
        let week = try run(choices: [(.wednesday, "2026-08-20")]).week(of: Self.fiveDays)

        #expect(week.map(\.weekday) == Weekday.wednesday.week)
        #expect(
            week.map { $0.sessions.map(\.name) } == [
                ["Monday"], ["Tuesday"], [], ["Thursday"], ["Friday"], ["Saturday"], [],
            ])
    }

    /// Issue 113, open: a run started in the middle of its program's week has weeks that open on the day it
    /// started, listed from the program's day. Nothing here answers it.
    @Test func aRunStartedMidWeekOpensOnItsStartDayAndIsListedFromThePrograms() throws {
        let run = try run(from: "2026-08-05")

        #expect(run.weekOpens == .wednesday)
        #expect(run.week(of: Self.fiveDays).map(\.weekday) == Weekday.sunday.week)
        #expect(
            run.week(of: Self.fiveDays).map { $0.sessions.map(\.name) } == [
                [], ["Monday"], ["Tuesday"], [], ["Thursday"], ["Friday"], ["Saturday"],
            ])
    }

    @Test func aChoiceToComeIsAddedLastAndNeverDatedBeforeTheOneBeforeItOrTheRunsFirstDay() throws {
        let run = try run(choices: [(.wednesday, "2026-08-20")])

        #expect(try run.choosing(.friday, on: day("2026-08-21")).weekStarts.map(\.chosenOn.iso).last == "2026-08-21")
        #expect(try run.choosing(.friday, on: day("2026-08-21")).weekOpens == .friday)
        #expect(try run.choosing(.friday, on: day("2026-08-19")).weekStarts.map(\.chosenOn.iso).last == "2026-08-20")
        #expect(
            try self.run().choosing(.friday, on: day("2026-08-01")).weekStarts.map(\.chosenOn.iso) == ["2026-08-03"])
    }

    /// Review: nor before the day he last resumed, on a phone whose date went back across it.
    @Test func aChoiceToComeIsNeverDatedBeforeTheLastResume() throws {
        let run = try run(pauses: [("2026-08-10", "2026-08-12"), ("2026-08-21", "2026-09-01")])

        #expect(try run.choosing(.wednesday, on: day("2026-08-31")).weekStarts.map(\.chosenOn.iso) == ["2026-09-01"])
        #expect(try run.choosing(.wednesday, on: day("2026-09-02")).weekStarts.map(\.chosenOn.iso) == ["2026-09-02"])
    }

    // MARK: Fixtures

    /// The overview demo's week: five sessions, Wednesday and Sunday off, each named for the day the program
    /// writes it on.
    private static let fiveDays = Program(
        id: "five-days",
        name: "Five Days",
        goal: "Strength",
        level: "Intermediate",
        line: "Eleven weeks of five days.",
        blocks: [.init("Only", weeks: 11)],
        weekStart: .sunday,
        sessions: [
            .init("Monday", on: .monday), .init("Tuesday", on: .tuesday), .init("Thursday", on: .thursday),
            .init("Friday", on: .friday), .init("Saturday", on: .saturday),
        ]
    )

    /// A run of the five days from `start`, with `choices` as the day chosen for its week to open on and the day
    /// it was chosen, and `pauses` as the days he paused and resumed (nil: not yet).
    private func run(
        from start: String = "2026-08-03",
        choices: [(Weekday, String)] = [],
        pauses: [(String, String?)] = []
    ) throws -> ProgramRun {
        ProgramRun(
            programID: Self.fiveDays.id,
            startedOn: try day(start),
            pauses: try pauses.map { ProgramPause(pausedOn: try day($0.0), resumedOn: try $0.1.map(day)) },
            weekStarts: try choices.map { ProgramWeekStart(weekday: $0.0, chosenOn: try day($0.1)) }
        )
    }

    private func days(_ sessions: [ScheduledSession]) -> [String?] {
        sessions.map { $0.day?.iso }
    }

    private func everyDay(of run: ProgramRun) -> [String?] {
        (1...Self.fiveDays.weekCount).flatMap { days(run.sessions(inWeek: $0, of: Self.fiveDays)) }
    }

    private func day(_ iso: String) throws -> Day {
        try #require(Day(iso: iso))
    }
}
