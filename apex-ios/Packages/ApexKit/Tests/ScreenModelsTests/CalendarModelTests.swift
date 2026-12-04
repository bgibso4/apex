import Core
import Foundation
import ScreenModels
import Store
import Testing
import Training

/// Calendar's month (Calendar Demo; calendar-decisions, the Locked table): each day by the record as Home's This
/// week reads it, the range from the first workout to the run's last month, and the program and block rows.
/// Pillars from Sunday, Aug 2 2026 (Sunday to Friday, Saturday rest; Hypertrophy 1 to 5, Strength 6 to 10,
/// Realization 11), today Thursday, Aug 20; Pillars Hypertrophy before it, from Sunday, Jul 5.
struct CalendarModelTests {
    private struct Unexpected: Error {}

    private static let zone = TimeZone(identifier: "America/Chicago") ?? .gmt
    private static let power = "athletic-power-conditioning"
    private static let heavyPull = "upper-strength-heavy-pull"
    private static let tuesday = "run-hips"
    private let store: Store

    init() throws {
        store = try Store(.inMemory)
    }

    private static func day(_ iso: String) throws -> Day { try #require(Day(iso: iso)) }

    private static func moment(_ iso: String) throws -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        let parts = iso.split(separator: "-").compactMap { Int($0) }
        return try #require(
            calendar.date(from: DateComponents(year: parts[0], month: parts[1], day: parts[2], hour: 7)))
    }

    private func done(_ session: String, week: Int, on iso: String) throws {
        let start = try Self.moment(iso)
        try store.startWorkout(week: week, sessionID: session, at: start, in: Self.zone)
        try store.finishWorkout(at: start.addingTimeInterval(3_600))
    }

    /// Both runs, with workouts on Jul 5, Aug 9, Aug 10, Aug 16, and Tuesday Aug 11's session done Saturday Aug 15.
    private func fill() throws {
        try store.startRun(of: "pillars-hypertrophy", on: try Self.day("2026-07-05"))
        try done(Self.power, week: 1, on: "2026-07-05")
        try store.startRun(of: "pillars", on: try Self.day("2026-08-02"))
        try done(Self.power, week: 2, on: "2026-08-09")
        try done(Self.heavyPull, week: 2, on: "2026-08-10")
        try done(Self.tuesday, week: 2, on: "2026-08-15")
        try done(Self.power, week: 3, on: "2026-08-16")
    }

    private func calendar(on iso: String = "2026-08-20", storage: (any AppStorage)? = nil) throws -> CalendarModel {
        let today = try Self.day(iso)
        return ProgramsModel(programs: Program.builtIn, storage: storage ?? store, today: { today }).calendar()
    }

    private func rows(_ model: CalendarModel) throws -> [CalendarRow] {
        guard case .loaded(let rows) = model.rows else { throw Unexpected() }
        return rows
    }

    private func days(_ model: CalendarModel) throws -> [Day: CalendarDay] {
        var days: [Day: CalendarDay] = [:]
        for case .week(let week) in try rows(model) {
            for case let day? in week { days[day.day] = day }
        }
        return days
    }

    private func mark(_ iso: String, in model: CalendarModel) throws -> CalendarDay.Mark {
        try #require(try days(model)[try Self.day(iso)]).mark
    }

    @Test func itOpensOnTodaysMonth() throws {
        try fill()
        let model = try calendar()
        #expect(model.month == Month(containing: try Self.day("2026-08-20")))
        #expect(model.title == "August 2026")
        #expect(!model.isOffToday)
    }

    @Test func weeksOpenOnTheRunsDay() throws {
        try fill()
        let model = try calendar()
        #expect(model.letters == ["S", "M", "T", "W", "T", "F", "S"])
        let weeks = try rows(model).compactMap { row -> [CalendarDay?]? in
            if case .week(let days) = row { days } else { nil }
        }
        let first = try #require(weeks.first)
        #expect(first.count == 7)
        #expect(first[..<6].allSatisfy { $0 == nil })
        #expect(first[6]?.day == (try Self.day("2026-08-01")))
        #expect(first[6]?.number == "1")
    }

    @Test func daysReadAsHomesThisWeekReadsThem() throws {
        try fill()
        let model = try calendar()
        #expect(try mark("2026-08-10", in: model) == .done)
        #expect(try mark("2026-08-11", in: model) == .notLogged)
        #expect(try mark("2026-08-17", in: model) == .notLogged)
        #expect(try mark("2026-08-20", in: model) == .today)
        #expect(try days(model)[try Self.day("2026-08-20")]?.isToday == true)
        #expect(try mark("2026-08-24", in: model) == .planned)
        #expect(try mark("2026-08-22", in: model) == .none)
        #expect(try mark("2026-08-01", in: model) == .none)
    }

    @Test func aMovedSessionsDayIsDone() throws {
        try fill()
        #expect(try mark("2026-08-15", in: try calendar()) == .done)
    }

    @Test func todayDoneIsDoneAndStillToday() throws {
        try fill()
        try done("lower-strength-development", week: 3, on: "2026-08-20")
        let today = try #require(try days(try calendar())[try Self.day("2026-08-20")])
        #expect(today.mark == .done)
        #expect(today.isToday)
    }

    /// Ben, 2026-12-02: "just be green fill all the time ... we actually have a nice separator in the ... calendar
    /// itself for the program": an earlier program's done day is the moss circle, as the active one's.
    @Test func anEarlierProgramsDayIsFilledToo() throws {
        try fill()
        let model = try calendar()
        model.previous()
        #expect(model.title == "July 2026")
        #expect(try mark("2026-07-05", in: model) == .done)
        #expect(try mark("2026-07-04", in: model) == .none)
    }

    /// An earlier run's day planned with nothing logged that date is not logged, as the run the app is on's are: the
    /// record of what was missed does not end with the run (Ben, 2026-12-02, issue 234).
    @Test func anEarlierRunsMissedDayIsNotLogged() throws {
        try store.startRun(of: "pillars", on: try Self.day("2026-07-05"))
        try done(Self.power, week: 1, on: "2026-07-05")
        try store.startRun(of: "pillars-hypertrophy", on: try Self.day("2026-08-02"))
        let model = try calendar()
        model.previous()
        #expect(try mark("2026-07-05", in: model) == .done)
        #expect(try mark("2026-07-06", in: model) == .notLogged)
        #expect(try mark("2026-07-11", in: model) == .none)
    }

    @Test func theRangeRunsFromTheFirstWorkoutToTheRunsLastMonth() throws {
        try fill()
        let model = try calendar()
        model.previous()
        #expect(!model.canGoBack)
        model.previous()
        #expect(model.title == "July 2026")
        model.next()
        model.next()
        model.next()
        #expect(model.title == "October 2026")
        #expect(!model.canGoForward)
        model.next()
        #expect(model.title == "October 2026")
        #expect(model.isOffToday)
    }

    @Test func todayBringsTheMonthBack() throws {
        try fill()
        let model = try calendar()
        model.next()
        #expect(model.isOffToday)
        model.backToToday()
        #expect(model.title == "August 2026")
        #expect(!model.isOffToday)
    }

    @Test func aProgramsRowSitsAboveTheWeekItStartsIn() throws {
        try fill()
        let rows = try rows(try calendar())
        let label = try #require(rows.firstIndex(of: .program("Pillars · Hypertrophy · Aug 2")))
        guard case .week(let week) = rows[label + 1] else { throw Unexpected() }
        #expect(week.first??.day == (try Self.day("2026-08-02")))
    }

    @Test func aProgramOfOneBlockNamesNone() throws {
        try fill()
        let model = try calendar()
        model.previous()
        #expect(try rows(model).contains(.program("Pillars Hypertrophy · Jul 5")))
    }

    @Test func aBlocksRowSitsAboveTheWeekItStartsIn() throws {
        try fill()
        let model = try calendar()
        model.next()
        let rows = try rows(model)
        let label = try #require(rows.firstIndex(of: .block("Strength · Week 6")))
        guard case .week(let week) = rows[label + 1] else { throw Unexpected() }
        #expect(week.first??.day == (try Self.day("2026-09-06")))
        #expect(!rows.contains { if case .program = $0 { true } else { false } })
    }

    /// With no program active, the ended run's plan shows up to its last day: a day it planned with nothing logged
    /// is not logged, never rest (Ben, 2026-12-02, issue 234), and nothing after its last day is ringed.
    @Test func withNoProgramTheEndedRunsPlanShowsUpToItsLastDay() throws {
        try fill()
        try store.endRun(on: try Self.day("2026-08-18"))
        let model = try calendar()
        let marks = try days(model).values.map(\.mark)
        #expect(!marks.contains(.planned))
        #expect(try mark("2026-08-11", in: model) == .notLogged)
        #expect(try mark("2026-08-17", in: model) == .notLogged)
        #expect(try mark("2026-08-19", in: model) == .none)
        #expect(try mark("2026-08-24", in: model) == .none)
        #expect(try mark("2026-08-10", in: model) == .done)
        #expect(try mark("2026-08-20", in: model) == .today)
        #expect(model.letters.first == "S")
        model.next()
        #expect(model.title == "August 2026")
    }

    @Test func aFailedReadIsTheFailureNeverAnEmptyMonth() throws {
        try fill()
        let storage = FailingStorage(store)
        storage.failsHistoryRead = true
        guard case .failed = try calendar(storage: storage).rows else { throw Unexpected() }
    }

    /// As Home's refresh does it: Programs reads again, then Calendar is told storage changed.
    @Test func aChangeIsReadWhenCalendarIsNextShown() throws {
        let today = try Self.day("2026-08-20")
        let programs = ProgramsModel(programs: Program.builtIn, storage: store, today: { today })
        let model = programs.calendar()
        try fill()
        #expect(try mark("2026-08-10", in: model) != .done)
        programs.refresh()
        model.storageChanged()
        #expect(try mark("2026-08-10", in: model) != .done)
        model.appear()
        #expect(try mark("2026-08-10", in: model) == .done)
    }

    /// A program started mid-week: its row sits above the whole week it starts in (Locked "Boundary placement").
    @Test func aMidWeekStartNeverSplitsAWeek() throws {
        try store.startRun(of: "pillars", on: try Self.day("2026-08-05"))
        let rows = try rows(try calendar())
        let label = try #require(rows.firstIndex(of: .program("Pillars · Hypertrophy · Aug 5")))
        guard case .week(let week) = rows[label + 1] else { throw Unexpected() }
        #expect(week.first??.day == (try Self.day("2026-08-02")))
    }

    /// A session a pause leaves undated is on no day: bare, never dashed or ringed.
    @Test func aPausedRunsUndatedDaysAreBare() throws {
        try fill()
        try store.pauseRun(on: try Self.day("2026-08-18"))
        let model = try calendar()
        #expect(try mark("2026-08-19", in: model) == .none)
        #expect(try mark("2026-08-24", in: model) == .none)
    }

    /// With no program active, the weeks open on the day the run that ended last opened them on.
    @Test func withNoProgramTheEndedRunsWeekDayHolds() throws {
        try store.startRun(of: "pillars", on: try Self.day("2026-08-02"))
        try store.chooseWeekStart(.wednesday, on: try Self.day("2026-08-03"))
        try store.endRun(on: try Self.day("2026-08-18"))
        #expect(try calendar().letters.first == "W")
    }

    /// An earlier run names a block only once it trained in it: one ended before its Strength block has no row.
    @Test func anEarlierRunNamesOnlyTheBlocksItReached() throws {
        try store.startRun(of: "pillars", on: try Self.day("2026-07-05"))
        try done(Self.power, week: 1, on: "2026-07-05")
        try store.startRun(of: "pillars-hypertrophy", on: try Self.day("2026-08-02"))
        let model = try calendar()
        #expect(!(try rows(model).contains(.block("Strength · Week 6"))))
        model.previous()
        #expect(try rows(model).contains(.program("Pillars · Hypertrophy · Jul 5")))
    }

    /// Ben, 2026-12-03 (decisions page, card 1): a run scheduled ahead and ended before it begins is never run. Its
    /// first day is not a session missed, and it names no program row. (Calendar reads runs with a finished workout,
    /// so it never showed one: this holds it.)
    @Test func aRunEndedBeforeItBeginsIsNotInTheCalendar() throws {
        try fill()
        try store.endRun(on: try Self.day("2026-08-18"))
        try store.startRun(of: "pillars-hypertrophy", on: try Self.day("2026-09-06"))
        try store.endRun(on: try Self.day("2026-08-20"))
        let model = try calendar(on: "2026-09-10")
        #expect(model.title == "September 2026")
        #expect(try mark("2026-09-06", in: model) == .none)
        #expect(!(try rows(model).contains(.program("Pillars · Hypertrophy · Sep 6"))))
    }

    /// A month past the range once the run ends is brought back inside it at the next read.
    @Test func aReadBringsTheMonthBackInsideTheRange() throws {
        try fill()
        let today = try Self.day("2026-08-20")
        let programs = ProgramsModel(programs: Program.builtIn, storage: store, today: { today })
        let model = programs.calendar()
        model.next()
        model.next()
        try store.endRun(on: today)
        programs.refresh()
        model.storageChanged()
        model.appear()
        #expect(model.title == "August 2026")
    }
}
