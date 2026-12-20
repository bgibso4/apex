import Core
import ScreenModels
import Store
import TestSupport
import Testing
import Training

/// Home with a program: the line under the wordmark, the Today card and This week, all from the run as the store
/// holds it. The run is the Home demo's unless a test says otherwise: the sample Pillars, eleven weeks from Monday
/// 2026-08-03, training Monday, Tuesday, Thursday, Friday and Saturday (`design/export/app/home.dc.html`).
struct HomeRunTests {
    private let store: Store

    init() throws {
        store = try Store(.inMemory)
    }

    /// The mock's Thursday.
    @Test func aWorkoutDayNamesTodaysSession() throws {
        let home = try pillars(on: "2026-08-20")

        #expect(home.subheader == "Pillars · Week 3 of 11 · Hypertrophy")
        #expect(
            home.today
                == .workout(
                    ActionCard(
                        eyebrow: "Today · Thursday, Aug 20",
                        title: "Upper Strength · Heavy Pull",
                        line: "6 exercises",
                        primary: "Start Workout",
                        secondary: "Preview session"
                    )))
        #expect(home.card.tag == "Week 3 of 11")
    }

    /// Seven days of the calendar from the day the program's week opens on. A day the run plans a session on is
    /// ringed when it is ahead, and reads as not logged when it is behind today (Ben, 2026-11-30: "the days behind
    /// are ringed gray like days ahead. That shouldn't be true"): nothing records a session yet.
    @Test func theWeekIsTheCalendarsFromTheProgramsDay() throws {
        let week = try pillars(on: "2026-08-20").week

        #expect(week.map(\.letter) == ["S", "M", "T", "W", "T", "F", "S"])
        #expect(week.map(\.number) == ["16", "17", "18", "19", "20", "21", "22"])
        #expect(week.map(\.mark) == [.none, .notLogged, .notLogged, .none, .today, .planned, .planned])
    }

    @Test func aRestDaySaysWhatComesTomorrow() throws {
        let home = try pillars(on: "2026-08-19")

        #expect(
            home.today
                == .rest(
                    RestDayCard(
                        eyebrow: "Wednesday, Aug 19",
                        next: RestDayCard.Next(label: "Tomorrow", name: "Upper Strength · Heavy Pull")
                    )))
        #expect(home.week.map(\.mark) == [.none, .notLogged, .notLogged, .today, .planned, .planned, .planned])
        #expect(home.subheader == "Pillars · Week 3 of 11 · Hypertrophy")
    }

    /// The next session is not always tomorrow's: Foundations trains Monday, Wednesday and Friday.
    @Test func aRestDayBeforeAnotherNamesTheDayOfTheNextSession() throws {
        try store.startRun(of: "foundations", on: try day("2026-08-03"))

        let home = try home(on: "2026-08-08")

        #expect(
            home.today
                == .rest(
                    RestDayCard(
                        eyebrow: "Saturday, Aug 8", next: RestDayCard.Next(label: "Mon, Aug 10", name: "Session 1"))))
    }

    /// Review focus: a paused run on a later day. Nothing past the pause has a day, so nothing is planned, and Home
    /// never works a day out as if the pause ended today.
    @Test func aPausedRunShowsThePausedCardOnALaterDay() throws {
        try store.startRun(of: "pillars", on: try day("2026-08-03"))
        try store.pauseRun(on: try day("2026-08-20"))
        let paused = ActionCard(
            eyebrow: "Paused",
            title: "Since Thu, Aug 20",
            line: "Next: Upper Strength · Heavy Pull",
            primary: "Resume program",
            secondary: "Log a workout without a program"
        )

        let thatDay = try home(on: "2026-08-20")
        #expect(thatDay.today == .paused(paused))
        #expect(thatDay.subheader == "Pillars · Week 3 of 11 · Paused")
        // The mock: the days behind the pause are not logged, the ones after it have no ring.
        #expect(thatDay.week.map(\.mark) == [.none, .notLogged, .notLogged, .none, .today, .none, .none])
        #expect(thatDay.card.tag == "Paused · Week 3 of 11")

        let aWeekOn = try home(on: "2026-08-27")
        #expect(aWeekOn.today == .paused(paused))
        #expect(aWeekOn.subheader == "Pillars · Week 3 of 11 · Paused")
        #expect(aWeekOn.week.map(\.number) == ["23", "24", "25", "26", "27", "28", "29"])
        #expect(aWeekOn.week.map(\.mark) == [.none, .none, .none, .none, .today, .none, .none])
    }

    /// Review focus: a changed week start. Wednesday chosen in week 3: week 4 opens on Wednesday the 26th with
    /// Monday's session, so the Thursday after is Tuesday's session and Friday is free. The program's own weekdays
    /// would say Heavy Pull on Thursday and a session on Friday.
    @Test func afterAChangedWeekTheStripFollowsTheRun() throws {
        try store.startRun(of: "pillars", on: try day("2026-08-03"))
        try store.chooseWeekStart(.wednesday, on: try day("2026-08-20"))

        let home = try home(on: "2026-08-27")

        #expect(home.week.map(\.letter) == ["W", "T", "F", "S", "S", "M", "T"])
        #expect(home.week.map(\.number) == ["26", "27", "28", "29", "30", "31", "1"])
        #expect(home.week.map(\.mark) == [.notLogged, .today, .none, .planned, .planned, .planned, .none])
        guard case .workout(let card) = home.today else {
            Issue.record("The Thursday after the change is not a workout day: \(home.today)")
            return
        }
        #expect(card.title == "Upper Strength · Heavy Push")
        #expect(home.subheader == "Pillars · Week 4 of 11 · Hypertrophy")
    }

    /// Review focus: a run started in the middle of its program's week (issue 113, open). The strip still opens on
    /// the program's day, and only the days the run dates are ringed: none before its first.
    @Test func aRunStartedMidWeekIsRingedOnItsOwnDays() throws {
        try store.startRun(of: "pillars", on: try day("2026-08-05"))

        let home = try home(on: "2026-08-05")

        #expect(home.week.map(\.number) == ["2", "3", "4", "5", "6", "7", "8"])
        #expect(home.week.map(\.mark) == [.none, .none, .none, .today, .planned, .planned, .planned])
        #expect(
            home.today
                == .rest(
                    RestDayCard(
                        eyebrow: "Wednesday, Aug 5",
                        next: RestDayCard.Next(label: "Tomorrow", name: "Upper Strength · Heavy Pull")
                    )))
    }

    /// Review focus: the run's last day, a Sunday with nothing on it and nothing after.
    @Test func theLastRestDayHasNoFootnote() throws {
        let home = try pillars(on: "2026-10-18")

        #expect(home.today == .rest(RestDayCard(eyebrow: "Sunday, Oct 18", next: nil)))
        #expect(home.subheader == "Pillars · Week 11 of 11 · Peak")
    }

    /// Review focus: past its last week the run is still the app's. Home offers the way on, not a rest day for ever.
    @Test func pastItsLastWeekHomeShowsUpNext() throws {
        let home = try pillars(on: "2026-10-19")

        #expect(
            home.today
                == .upNext(
                    ActionCard(
                        eyebrow: "Up next",
                        title: "Pick your next program",
                        line: "Your history and PRs carry over.",
                        primary: "Choose next program",
                        secondary: "Log a workout without a program"
                    )))
        #expect(home.subheader == "Pillars · Complete")
        #expect(home.week.map(\.mark) == [.none, .today, .none, .none, .none, .none, .none])
        #expect(home.card.tag == nil)
    }

    /// A phone whose date went back: the run has not begun. Home rests until its first session.
    @Test func beforeItsFirstDayHomeRestsUntilTheFirstSession() throws {
        let home = try pillars(on: "2026-08-01")

        #expect(
            home.today
                == .rest(
                    RestDayCard(
                        eyebrow: "Saturday, Aug 1",
                        next: RestDayCard.Next(label: "Mon, Aug 3", name: "Lower Strength · Squat")
                    )))
        #expect(home.subheader == "Pillars")
    }

    /// One block has no name worth saying: the Home demo leaves it out.
    @Test func aOneBlockProgramNamesNoBlock() throws {
        try store.startRun(of: "rebuild", on: try day("2026-08-03"))

        #expect(try home(on: "2026-08-03").subheader == "Rebuild · Week 1 of 4")
    }

    /// No program has two sessions on a day. One that did would have one Today card, as Change schedule's Your
    /// week has one row.
    @Test func twoSessionsOnOneDayShareTheCard() throws {
        let twice = Program(
            id: "twice",
            name: "Twice",
            goal: "Hybrid",
            level: "All levels",
            line: "Two a day.",
            blocks: [.init("Only", weeks: 2)],
            weekStart: .sunday,
            sessions: [.init("Lift", on: .monday), .init("Run", on: .monday)]
        )
        try store.startRun(of: twice.id, on: try day("2026-08-03"))
        let today = try day("2026-08-03")

        let model = HomeModel(programs: ProgramsModel(programs: [twice], storage: store) { today })

        guard case .loaded(.active(let home)) = model.program, case .workout(let card) = home.today else {
            Issue.record("Home does not show a workout day: \(model.program)")
            return
        }
        #expect(card.title == "Lift, Run")
    }

    /// Home on `iso`, with the demo's run of Pillars.
    private func pillars(on iso: String) throws -> HomeRun {
        try store.startRun(of: "pillars", on: try day("2026-08-03"))
        return try home(on: iso)
    }

    /// Home on `iso`, as it reads the store.
    private func home(on iso: String) throws -> HomeRun {
        let today = try day(iso)
        let model = HomeModel(programs: ProgramsModel(programs: Program.samples, storage: store) { today })
        guard case .loaded(.active(let home)) = model.program else {
            Issue.record("Home does not show an active program: \(model.program)")
            throw NoProgram()
        }
        return home
    }

    private struct NoProgram: Error {}

    private func day(_ iso: String) throws -> Day {
        try #require(Day(iso: iso))
    }
}
