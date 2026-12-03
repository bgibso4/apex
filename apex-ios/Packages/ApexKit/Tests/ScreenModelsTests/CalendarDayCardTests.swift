import Core
import Foundation
import ScreenModels
import Store
import TestSupport
import Testing
import Training

/// Calendar's day and its card (calendar-decisions, the Locked table: "Single day" 1a as amended by 12b, "Missed
/// day" 6a, "Moved sessions" 10a, "Multiple sessions per day" 13b, "Rest days", "Open state"). Pillars from Sunday,
/// Aug 2 2026 (Sunday to Friday, Saturday rest; Hypertrophy 1 to 5), today Thursday, Aug 20 (week 3); Pillars
/// Hypertrophy before it, from Sunday, Jul 5.
struct CalendarDayCardTests {
    private static let zone = TimeZone(identifier: "America/Chicago") ?? .gmt
    private static let sunday = "athletic-power-conditioning"
    private static let monday = "upper-strength-heavy-pull"
    private static let tuesday = "run-hips"
    private let store: Store

    init() throws {
        store = try Store(.inMemory)
    }

    private static func day(_ iso: String) throws -> Day { try #require(Day(iso: iso)) }

    private static func moment(_ iso: String, hour: Int, minute: Int) throws -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        let parts = iso.split(separator: "-").compactMap { Int($0) }
        return try #require(
            calendar.date(
                from: DateComponents(year: parts[0], month: parts[1], day: parts[2], hour: hour, minute: minute)))
    }

    private func done(_ session: String, week: Int, on iso: String, hour: Int = 7, minute: Int = 0) throws {
        let start = try Self.moment(iso, hour: hour, minute: minute)
        try store.startWorkout(week: week, sessionID: session, at: start, in: Self.zone)
        try store.finishWorkout(at: start.addingTimeInterval(3_600))
    }

    /// Both runs: Jul 5 in the earlier one; Aug 9, Tuesday Aug 11's session done Saturday Aug 15, and Aug 18's two
    /// (Monday's, moved, that morning; Tuesday's own that evening). Nothing on Monday, Aug 17.
    private func fill() throws {
        try store.startRun(of: "pillars-hypertrophy", on: try Self.day("2026-07-05"))
        try done(Self.sunday, week: 1, on: "2026-07-05")
        try store.startRun(of: "pillars", on: try Self.day("2026-08-02"))
        try done(Self.sunday, week: 2, on: "2026-08-09")
        try done(Self.tuesday, week: 2, on: "2026-08-15")
        try done(Self.monday, week: 3, on: "2026-08-18", hour: 6, minute: 10)
        try done(Self.tuesday, week: 3, on: "2026-08-18", hour: 18, minute: 40)
    }

    private func calendar(recovery: (any RecoverySource)? = SampleRecovery()) throws -> CalendarModel {
        let today = try Self.day("2026-08-20")
        return ProgramsModel(programs: Program.builtIn, storage: store, today: { today })
            .calendar(recovery: recovery)
    }

    private static func name(_ session: String) throws -> String {
        let pillars = try #require(Program.builtIn.first { $0.id == "pillars" })
        return try #require(pillars.sessions.first { $0.id == session }).name
    }

    private static func session(on weekday: Weekday) throws -> Program.Session {
        let pillars = try #require(Program.builtIn.first { $0.id == "pillars" })
        return try #require(pillars.sessions.first { $0.weekday == weekday })
    }

    private func card(_ iso: String, in model: CalendarModel) throws -> CalendarDayCard {
        model.pick(try Self.day(iso))
        #expect(model.cards.count == 1)
        return try #require(model.cards.first)
    }

    /// A day an ended run planned, with nothing logged that date, is that run's missed day, never rest: Ben's
    /// skipped Sunday in his imported Functional Athlete run read "Rest day" (2026-12-02, issue 234).
    @Test func anEndedRunsMissedDaySaysNotLoggedUnderItsProgram() throws {
        try store.startRun(of: "pillars", on: try Self.day("2026-07-05"))
        try done(Self.sunday, week: 1, on: "2026-07-05")
        try store.startRun(of: "pillars-hypertrophy", on: try Self.day("2026-08-02"))
        let card = try card("2026-07-06", in: try calendar())
        #expect(card.eyebrow == "Mon, Jul 6 · Pillars")
        #expect(card.title == (try Self.session(on: .monday)).name)
        #expect(card.line == "Not logged")
        #expect(!card.opens)
    }

    /// The day one run ended and the next started is the next run's: never a miss of the ended one (review of
    /// issue 234's fix).
    @Test func theDayAProgramIsSwitchedIsTheNextRunsDay() throws {
        try store.startRun(of: "pillars", on: try Self.day("2026-07-05"))
        try done(Self.sunday, week: 1, on: "2026-07-05")
        try store.startRun(of: "pillars-hypertrophy", on: try Self.day("2026-08-02"))
        let card = try card("2026-08-02", in: try calendar())
        #expect(!card.eyebrow.hasSuffix("· Pillars"))
        #expect(card.eyebrow.hasPrefix("Sun, Aug 2 · Week 1"))
    }

    @Test func itOpensOnTodayWithTodaysPlannedCard() throws {
        try fill()
        let model = try calendar()
        #expect(model.selected == (try Self.day("2026-08-20")))
        let today = try #require(model.cards.first)
        #expect(model.cards.count == 1)
        #expect(today.eyebrow == "Today · Thu, Aug 20")
        #expect(today.title == (try Self.session(on: .thursday)).name)
        #expect(today.line == "\((try Self.session(on: .thursday)).exercises.count) exercises")
        #expect(!today.isMoved)
        #expect(today.recovery?.recovery == "78%")
        #expect(today.recovery?.sleep == "84%")
        #expect(today.recovery?.strain == "6.2")
    }

    @Test func aDoneDaysCardIsTheWorkoutByItsNumbers() throws {
        try fill()
        let card = try card("2026-08-09", in: try calendar())
        #expect(card.eyebrow == "Sun, Aug 9 · Week 2 · Hypertrophy")
        #expect(card.title == (try Self.name(Self.sunday)))
        // One day's workout says no time; no sets were logged, and no PR is said with none.
        let line = try #require(card.line)
        #expect(line.hasPrefix("60 min · 0 of "))
        #expect(line.hasSuffix(" sets"))
        #expect(!card.isMoved)
        #expect(card.recovery != nil)
    }

    @Test func aSessionDoneOnAnotherDayIsTaggedMoved() throws {
        try fill()
        let card = try card("2026-08-15", in: try calendar())
        #expect(card.title == (try Self.name(Self.tuesday)))
        #expect(card.isMoved)
    }

    @Test func twoSessionsOnADayAreTwoCardsInTheOrderDone() throws {
        try fill()
        let model = try calendar()
        model.pick(try Self.day("2026-08-18"))
        #expect(model.cards.count == 2)
        let first = try #require(model.cards.first)
        let second = try #require(model.cards.last)
        #expect(first.eyebrow == "Tue, Aug 18 · Week 3 · Hypertrophy")
        #expect(first.title == (try Self.name(Self.monday)))
        #expect(first.isMoved)
        #expect(first.line?.hasPrefix("6:10 AM · 60 min · ") == true)
        #expect(second.eyebrow == "Same day")
        #expect(second.title == (try Self.name(Self.tuesday)))
        #expect(!second.isMoved)
        #expect(second.line?.hasPrefix("6:40 PM · 60 min · ") == true)
        // The day's recovery on both (13b).
        #expect(first.recovery != nil && first.recovery == second.recovery)
    }

    @Test func aMissedDaySaysNotLoggedWithNoRecovery() throws {
        try fill()
        let card = try card("2026-08-17", in: try calendar())
        #expect(card.eyebrow == "Mon, Aug 17 · Week 3 · Hypertrophy")
        #expect(card.title == (try Self.session(on: .monday)).name)
        #expect(card.line == "Not logged")
        #expect(card.recovery == nil)
    }

    @Test func anUpcomingDaySaysItsExercisesNeverItsLength() throws {
        try fill()
        let card = try card("2026-08-24", in: try calendar())
        #expect(card.eyebrow == "Mon, Aug 24 · Week 4 · Hypertrophy")
        #expect(card.title == (try Self.session(on: .monday)).name)
        #expect(card.line == "\((try Self.session(on: .monday)).exercises.count) exercises")
        #expect(card.recovery == nil)
    }

    @Test func aRestDayIsRestWithNoRecovery() throws {
        try fill()
        let card = try card("2026-08-22", in: try calendar())
        #expect(card.eyebrow == "Sat, Aug 22 · Week 3 · Hypertrophy")
        #expect(card.title == "Rest day")
        #expect(card.line == nil)
        #expect(card.recovery == nil)
    }

    @Test func anEarlierProgramsDayNamesItsProgram() throws {
        try fill()
        let card = try card("2026-07-05", in: try calendar())
        #expect(card.eyebrow == "Sun, Jul 5 · Pillars Hypertrophy")
        #expect(card.title == (try Self.name(Self.sunday)))
    }

    @Test func withNoProgramTodayIsARestDay() throws {
        let model = try calendar()
        let card = try #require(model.cards.first)
        #expect(card.eyebrow == "Today · Thu, Aug 20")
        #expect(card.title == "Rest day")
        #expect(card.recovery == nil)
    }

    @Test func withNoSourceNoRecoveryIsShown() throws {
        try fill()
        let model = try calendar(recovery: nil)
        #expect(model.cards.first?.recovery == nil)
    }

    @Test func flippingTheMonthKeepsThePickAndTodayBringsItBack() throws {
        try fill()
        let model = try calendar()
        let picked = try Self.day("2026-08-17")
        model.pick(picked)
        model.next()
        #expect(model.selected == picked)
        #expect(model.cards.first?.line == "Not logged")
        model.backToToday()
        #expect(model.selected == (try Self.day("2026-08-20")))
        #expect(model.cards.first?.eyebrow == "Today · Thu, Aug 20")
    }

    @Test func aSessionMovedIntoTheNextWeekIsHeadedByItsDatesWeek() throws {
        try fill()
        // Week 2's Wednesday session, done Monday Aug 17 in week 3.
        let wednesday = try Self.session(on: .wednesday)
        try done(wednesday.id, week: 2, on: "2026-08-17")
        let card = try card("2026-08-17", in: try calendar())
        #expect(card.eyebrow == "Mon, Aug 17 · Week 3 · Hypertrophy")
        #expect(card.isMoved)
    }

    @Test func aWorkoutDoneTodayIsHeadedToday() throws {
        try fill()
        try done((try Self.session(on: .thursday)).id, week: 3, on: "2026-08-20")
        let model = try calendar()
        #expect(model.cards.first?.eyebrow == "Today · Thu, Aug 20")
        #expect(model.cards.first?.line?.hasPrefix("60 min · ") == true)
    }

    @Test func aWorkoutWrittenWhileOpenIsCardedWhenNextShown() throws {
        try fill()
        let model = try calendar()
        model.pick(try Self.day("2026-08-17"))
        try done((try Self.session(on: .wednesday)).id, week: 3, on: "2026-08-17")
        model.storageChanged()
        model.appear()
        #expect(model.cards.first?.line?.hasPrefix("60 min · ") == true)
    }

    @Test func aFailedReadHasNoCards() throws {
        try fill()
        let today = try Self.day("2026-08-20")
        let storage = FailingStorage(store)
        storage.failsHistoryRead = true
        let model = ProgramsModel(programs: Program.builtIn, storage: storage, today: { today })
            .calendar(recovery: SampleRecovery())
        #expect(model.cards.isEmpty)
    }
}
