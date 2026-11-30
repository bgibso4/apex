import Core
import Testing
import Training

/// Where a run's weeks and sessions land once it has been paused. The rule is turn 19's of overview-decisions,
/// locked: you pick up at the session you left off, on its own weekday, the next time that weekday comes round;
/// the days before it are free; nothing is skipped because of a pause; later weeks move by whole weeks.
struct PausedRunTests {
    /// Turn 19's diagram: weeks from Sunday, sessions 1 to 6 on Sunday to Friday. He did 1 to 3, was away from
    /// Wednesday, and is back on Monday: 4 to 6 on that week's Wednesday to Friday, week 5 the Sunday after.
    @Test func heComesBackToTheSessionHeLeftOnItsOwnWeekday() throws {
        let sixDays = program(sessions: Self.sundayToFriday)
        // Week 4 opens on Sunday 2026-08-23.
        let run = try run(of: sixDays, from: "2026-08-02", pauses: [("2026-08-26", "2026-08-31")])

        #expect(
            days(run.sessions(inWeek: 4, of: sixDays)) == [
                "2026-08-23", "2026-08-24", "2026-08-25", "2026-09-02", "2026-09-03", "2026-09-04",
            ])
        #expect(run.firstDay(ofWeek: 4, of: sixDays)?.iso == "2026-08-23")
        #expect(run.firstDay(ofWeek: 5, of: sixDays)?.iso == "2026-09-06")
        #expect(run.lastDay(ofWeek: 4, of: sixDays)?.iso == "2026-09-05")
        // Monday and Tuesday are free, and still week 4.
        #expect(try run.week(on: day("2026-08-31"), of: sixDays) == 4)
        #expect(try run.week(on: day("2026-09-06"), of: sixDays) == 5)
    }

    /// Review focus: paused for days that are not whole weeks. The overview demo's run (Pillars, from Monday
    /// 2026-08-03), paused on Thursday 2026-08-20 before that day's session and resumed the Tuesday after.
    @Test func aPauseOfFiveDaysMovesTheRestOfTheRunAWholeWeek() throws {
        let run = try run(of: Self.fiveDays, from: "2026-08-03", pauses: [("2026-08-20", "2026-08-25")])

        #expect(
            days(run.sessions(inWeek: 3, of: Self.fiveDays)) == [
                "2026-08-17", "2026-08-18", "2026-08-27", "2026-08-28", "2026-08-29",
            ])
        #expect(run.firstDay(ofWeek: 3, of: Self.fiveDays)?.iso == "2026-08-17")
        #expect(run.firstDay(ofWeek: 4, of: Self.fiveDays)?.iso == "2026-08-31")
        #expect(run.lastDay(of: Self.fiveDays)?.iso == "2026-10-25")
        #expect(try run.week(on: day("2026-08-25"), of: Self.fiveDays) == 3)
        #expect(try run.week(on: day("2026-08-30"), of: Self.fiveDays) == 3)
        #expect(try run.week(on: day("2026-08-31"), of: Self.fiveDays) == 4)
    }

    /// Review focus: back before the day of the session he left off, the same day included. Nothing was missed, so
    /// nothing moves.
    @Test(arguments: [
        ("2026-08-20", "2026-08-20"), ("2026-08-19", "2026-08-20"), ("2026-08-19", "2026-08-19"),
        ("2026-08-23", "2026-08-24"),
    ])
    func resumedOnOrBeforeTheNextSessionsDayNothingMoves(paused: String, resumed: String) throws {
        let untouched = try run(of: Self.fiveDays, from: "2026-08-03")
        let run = try run(of: Self.fiveDays, from: "2026-08-03", pauses: [(paused, resumed)])

        #expect(everyDay(of: run, in: Self.fiveDays) == everyDay(of: untouched, in: Self.fiveDays))
        #expect(run.lastDay(of: Self.fiveDays) == untouched.lastDay(of: Self.fiveDays))
    }

    /// The session left off comes back the first time its weekday comes round on or after the day he resumes: on
    /// that very day, when it is that weekday.
    @Test func resumedOnTheSessionsOwnWeekdayItIsThatDay() throws {
        let run = try run(of: Self.fiveDays, from: "2026-08-03", pauses: [("2026-08-20", "2026-08-27")])

        #expect(days(run.sessions(inWeek: 3, of: Self.fiveDays)).dropFirst(2).first == "2026-08-27")
        #expect(run.lastDay(of: Self.fiveDays)?.iso == "2026-10-25")
    }

    /// And the day after that weekday, a week further on.
    @Test func resumedTheDayAfterTheSessionsWeekdayItWaitsForTheNext() throws {
        let run = try run(of: Self.fiveDays, from: "2026-08-03", pauses: [("2026-08-20", "2026-08-28")])

        #expect(
            days(run.sessions(inWeek: 3, of: Self.fiveDays)) == [
                "2026-08-17", "2026-08-18", "2026-09-03", "2026-09-04", "2026-09-05",
            ])
        #expect(run.lastDay(of: Self.fiveDays)?.iso == "2026-11-01")
    }

    @Test func aLongPauseMovesTheRunByWholeWeeks() throws {
        // 23 days away: Thursday's session comes back four Thursdays on.
        let run = try run(of: Self.fiveDays, from: "2026-08-03", pauses: [("2026-08-20", "2026-09-12")])

        #expect(days(run.sessions(inWeek: 3, of: Self.fiveDays)).dropFirst(2).first == "2026-09-17")
        #expect(run.firstDay(ofWeek: 4, of: Self.fiveDays)?.iso == "2026-09-21")
        #expect(run.lastDay(of: Self.fiveDays)?.iso == "2026-11-15")
    }

    /// Paused after the week's last session: the week he comes back to is the next one, whole, and the week he
    /// left runs on until it opens.
    @Test func pausedAfterTheWeeksLastSessionTheNextWeekMovesWhole() throws {
        // Saturday's session is on 2026-08-22; he pauses on Sunday 23 and is back on Wednesday September 2.
        let run = try run(of: Self.fiveDays, from: "2026-08-03", pauses: [("2026-08-23", "2026-09-02")])

        #expect(days(run.sessions(inWeek: 3, of: Self.fiveDays)).last == "2026-08-22")
        #expect(run.firstDay(ofWeek: 4, of: Self.fiveDays)?.iso == "2026-09-07")
        #expect(days(run.sessions(inWeek: 4, of: Self.fiveDays)).first == "2026-09-07")
        #expect(run.lastDay(ofWeek: 3, of: Self.fiveDays)?.iso == "2026-09-06")
        #expect(try run.week(on: day("2026-09-02"), of: Self.fiveDays) == 3)
    }

    /// Paused on the day a week opens: that week has opened, and all of it is still to train.
    @Test func pausedOnTheDayAWeekOpensThatWeekIsTheOneHeIsIn() throws {
        let run = try run(of: Self.fiveDays, from: "2026-08-03", pauses: [("2026-08-17", "2026-08-19")])

        #expect(run.firstDay(ofWeek: 3, of: Self.fiveDays)?.iso == "2026-08-17")
        #expect(days(run.sessions(inWeek: 3, of: Self.fiveDays)).first == "2026-08-24")
        #expect(run.firstDay(ofWeek: 4, of: Self.fiveDays)?.iso == "2026-08-31")
        #expect(try run.week(on: day("2026-08-19"), of: Self.fiveDays) == 3)
    }

    /// Review focus: a second pause is worked out on the schedule the first left.
    @Test func aSecondPauseIsWorkedOutOnWhatTheFirstLeft() throws {
        let run = try run(
            of: Self.fiveDays,
            from: "2026-08-03",
            pauses: [("2026-08-20", "2026-08-25"), ("2026-09-01", "2026-09-09")]
        )

        // After the first, week 4 is Monday August 31 to Sunday September 6. Paused on its Tuesday, back on the
        // Wednesday after: Tuesday's session and all after it are two weeks on.
        #expect(
            days(run.sessions(inWeek: 4, of: Self.fiveDays)) == [
                "2026-08-31", "2026-09-15", "2026-09-17", "2026-09-18", "2026-09-19",
            ])
        #expect(run.firstDay(ofWeek: 5, of: Self.fiveDays)?.iso == "2026-09-21")
        #expect(run.lastDay(of: Self.fiveDays)?.iso == "2026-11-08")
    }

    /// Each pause is worked out on what the pauses that began before it left, whatever order they come in.
    @Test func pausesCountInTheOrderTheyBegan() throws {
        let inOrder = [("2026-08-20", "2026-08-25"), ("2026-09-01", "2026-09-09")] as [(String, String?)]
        let run = try run(of: Self.fiveDays, from: "2026-08-03", pauses: inOrder)
        let shuffled = try self.run(of: Self.fiveDays, from: "2026-08-03", pauses: inOrder.reversed())

        #expect(everyDay(of: shuffled, in: Self.fiveDays) == everyDay(of: run, in: Self.fiveDays))
        #expect(shuffled.lastDay(of: Self.fiveDays)?.iso == "2026-11-08")
    }

    /// Nothing is skipped because of a pause, nothing comes earlier, and every session stays on its weekday:
    /// whatever the pauses, rows a restore could bring that the app would never write included (out of order,
    /// overlapping, before the run began, past its end).
    @Test(arguments: [
        [("2026-08-20", "2026-08-25")],
        [("2026-08-20", "2026-08-25"), ("2026-09-01", "2026-09-09")],
        [("2026-09-01", "2026-09-09"), ("2026-08-20", "2026-08-25")],
        [("2026-08-20", "2026-09-30"), ("2026-08-22", "2026-08-23")],
        [("2026-07-01", "2026-07-20")],
        [("2026-07-01", "2026-08-12")],
        [("2026-12-01", "2026-12-20")],
        [("2026-08-20", "2026-08-25"), ("2026-08-20", "2026-08-25")],
    ])
    func aPauseSkipsNothingAndMovesNothingEarlier(pauses: [(String, String)]) throws {
        let untouched = try run(of: Self.fiveDays, from: "2026-08-03")
        let run = try run(of: Self.fiveDays, from: "2026-08-03", pauses: pauses.map { ($0.0, $0.1) })

        let before = (1...11).flatMap { untouched.sessions(inWeek: $0, of: Self.fiveDays) }
        let after = (1...11).flatMap { run.sessions(inWeek: $0, of: Self.fiveDays) }
        #expect(after.map(\.session) == before.map(\.session))
        for (moved, planned) in zip(after, before) {
            let day = try #require(moved.day)
            let was = try #require(planned.day)
            #expect(day >= was)
            #expect(day.days(since: was).isMultiple(of: 7))
        }
        let dated = after.compactMap(\.day)
        #expect(dated == dated.sorted())
    }

    /// While he is paused nothing past the pause has a day: not the sessions from the one he left off, not the
    /// opening of a later week, not the run's last day. What is behind the pause keeps its days.
    @Test func whilePausedNothingPastThePauseHasADay() throws {
        let run = try run(of: Self.fiveDays, from: "2026-08-03", pauses: [("2026-08-20", nil)])

        #expect(days(run.sessions(inWeek: 3, of: Self.fiveDays)) == ["2026-08-17", "2026-08-18", nil, nil, nil])
        #expect(days(run.sessions(inWeek: 2, of: Self.fiveDays)).last == "2026-08-15")
        #expect(days(run.sessions(inWeek: 4, of: Self.fiveDays)) == [nil, nil, nil, nil, nil])
        #expect(run.firstDay(ofWeek: 3, of: Self.fiveDays)?.iso == "2026-08-17")
        #expect(run.firstDay(ofWeek: 4, of: Self.fiveDays) == nil)
        #expect(run.lastDay(ofWeek: 3, of: Self.fiveDays) == nil)
        #expect(run.lastDay(ofWeek: 2, of: Self.fiveDays)?.iso == "2026-08-16")
        #expect(run.lastDay(of: Self.fiveDays) == nil)
    }

    /// Review focus: the day changes while he is paused. Nothing progresses: he is in the week he paused in.
    @Test(arguments: ["2026-08-20", "2026-08-21", "2026-09-29", "2027-03-01"])
    func whilePausedHeStaysInTheWeekHePausedIn(iso: String) throws {
        let run = try run(of: Self.fiveDays, from: "2026-08-03", pauses: [("2026-08-20", nil)])

        #expect(try run.week(on: day(iso), of: Self.fiveDays) == 3)
        #expect(try run.week(on: day("2026-08-12"), of: Self.fiveDays) == 2)
    }

    /// The session he picks up at is the first one planned on or after the day he paused: that day's, until a
    /// session can be recorded as done.
    @Test func theSessionLeftOffIsTheFirstPlannedOnOrAfterThePause() throws {
        let onItsDay = try run(of: Self.fiveDays, from: "2026-08-03", pauses: [("2026-08-20", nil)])
        let onARestDay = try run(of: Self.fiveDays, from: "2026-08-03", pauses: [("2026-08-19", nil)])
        let afterTheWeeksLast = try run(of: Self.fiveDays, from: "2026-08-03", pauses: [("2026-08-23", nil)])

        #expect(onItsDay.leftOff(of: Self.fiveDays)?.name == "Thursday")
        #expect(onARestDay.leftOff(of: Self.fiveDays)?.name == "Thursday")
        #expect(afterTheWeeksLast.leftOff(of: Self.fiveDays)?.name == "Monday")
    }

    @Test func aRunThatIsNotPausedHasNoSessionLeftOff() throws {
        let never = try run(of: Self.fiveDays, from: "2026-08-03")
        let resumed = try run(of: Self.fiveDays, from: "2026-08-03", pauses: [("2026-08-20", "2026-08-25")])

        #expect(never.leftOff(of: Self.fiveDays) == nil)
        #expect(resumed.leftOff(of: Self.fiveDays) == nil)
        #expect(never.openPause == nil)
        #expect(resumed.openPause == nil)
    }

    /// Paused with no session left to train (past the last one, or a program that has none): nothing moves, and
    /// there is nothing to pick up at.
    @Test func pausedWithNoSessionLeftNothingMoves() throws {
        let untouched = try run(of: Self.fiveDays, from: "2026-08-03")
        let pastTheLast = try run(of: Self.fiveDays, from: "2026-08-03", pauses: [("2026-10-18", "2026-11-20")])
        let stillPaused = try run(of: Self.fiveDays, from: "2026-08-03", pauses: [("2026-10-18", nil)])
        let empty = program(sessions: [])
        let ofNone = try run(of: empty, from: "2026-08-03", pauses: [("2026-08-20", "2026-09-20")])

        #expect(everyDay(of: pastTheLast, in: Self.fiveDays) == everyDay(of: untouched, in: Self.fiveDays))
        #expect(pastTheLast.lastDay(of: Self.fiveDays)?.iso == "2026-10-18")
        #expect(stillPaused.leftOff(of: Self.fiveDays) == nil)
        #expect(stillPaused.lastDay(of: Self.fiveDays)?.iso == "2026-10-18")
        #expect(ofNone.lastDay(of: empty)?.iso == "2026-10-18")
        #expect(ofNone.sessions(inWeek: 3, of: empty).isEmpty)
    }

    /// A run is told by its program and its first day: its pauses change while a screen shows it.
    @Test func aRunIsTheSameRunWhateverItsPauses() throws {
        let run = try run(of: Self.fiveDays, from: "2026-08-03")
        let paused = try self.run(of: Self.fiveDays, from: "2026-08-03", pauses: [("2026-08-20", nil)])
        let later = try self.run(of: Self.fiveDays, from: "2026-08-04")
        let other = try self.run(of: program(sessions: []), from: "2026-08-03")

        #expect(run.isSameRun(as: paused))
        #expect(paused.openPause == ProgramPause(pausedOn: try day("2026-08-20")))
        #expect(!run.isSameRun(as: later))
        #expect(!run.isSameRun(as: other))
    }

    /// The overview demo's week: five sessions, Monday, Tuesday, Thursday, Friday and Saturday, each named for
    /// its day. Eleven weeks.
    private static let fiveDays = Program(
        id: "five-days",
        name: "Five days",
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

    private static let sundayToFriday: [Program.Session] = [
        .init("One", on: .sunday), .init("Two", on: .monday), .init("Three", on: .tuesday),
        .init("Four", on: .wednesday), .init("Five", on: .thursday), .init("Six", on: .friday),
    ]

    private func program(sessions: [Program.Session]) -> Program {
        Program(
            id: "sessions",
            name: "Sessions",
            goal: "Strength",
            level: "Intermediate",
            line: "Eleven weeks of sessions.",
            blocks: [.init("Only", weeks: 11)],
            weekStart: .sunday,
            sessions: sessions
        )
    }

    /// A run of `program` from `start`, with `pauses` as the days he paused and resumed (nil: not yet).
    private func run(of program: Program, from start: String, pauses: [(String, String?)] = []) throws -> ProgramRun {
        ProgramRun(
            programID: program.id,
            startedOn: try day(start),
            pauses: try pauses.map { ProgramPause(pausedOn: try day($0.0), resumedOn: try $0.1.map(day)) }
        )
    }

    private func days(_ sessions: [ScheduledSession]) -> [String?] {
        sessions.map { $0.day?.iso }
    }

    private func everyDay(of run: ProgramRun, in program: Program) -> [String?] {
        (1...program.weekCount).flatMap { days(run.sessions(inWeek: $0, of: program)) }
    }

    private func day(_ iso: String) throws -> Day {
        try #require(Day(iso: iso))
    }
}
