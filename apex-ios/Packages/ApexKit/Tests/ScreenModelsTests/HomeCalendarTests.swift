import Core
import Foundation
import ScreenModels
import Store
import TestSupport
import Testing
import Training

/// Calendar from Home's This week card (calendar-decisions, "Inherited from Home": "Tapping the This week card on
/// Home opens Calendar"), and History from Calendar's History button (Locked "History list"), against the real
/// store in memory.
struct HomeCalendarTests {
    private struct Unexpected: Error {}
    private let store: Store
    private let today = Today("2026-08-20")

    init() throws {
        store = try Store(.inMemory)
    }

    private func app() throws -> AppModel {
        let today = today
        try store.startRun(of: "pillars", on: try #require(Day(iso: "2026-08-03")))
        return AppModel(
            home: HomeModel(programs: ProgramsModel(programs: Program.samples, storage: store) { today.day }))
    }

    private func finishAWorkout() throws {
        let start = Date(timeIntervalSince1970: 1_787_000_000)
        try store.startWorkout(week: 3, sessionID: "upper-strength-heavy-pull", at: start, in: .gmt)
        try store.finishWorkout(at: start.addingTimeInterval(3_600))
    }

    @Test func thisWeekOpensCalendar() throws {
        let home = try app().home

        home.openCalendar()

        guard case .calendar(let calendar) = try #require(home.path.last) else { throw Unexpected() }
        #expect(calendar.title == "August 2026")
        #expect(home.path.count == 1)
    }

    @Test func calendarsHistoryButtonPushesHistoryOverIt() throws {
        let home = try app().home
        try finishAWorkout()
        home.openCalendar()
        guard case .calendar(let calendar) = try #require(home.path.last) else { throw Unexpected() }

        calendar.openHistory()

        #expect(home.path.count == 2)
        guard case .history(let history) = try #require(home.path.last), case .groups(let groups) = history.content,
            let row = groups.first?.cards.first?.rows.first
        else { throw Unexpected() }
        history.open(row)
        guard case .sessionDetail = try #require(home.path.last) else { throw Unexpected() }
    }

    /// A write while Calendar is open under Home is read when it is next shown, as History's is.
    @Test func calendarOpenOnHomeReadsAgainAfterAWrite() throws {
        let app = try app()
        app.home.openCalendar()
        guard case .calendar(let calendar) = try #require(app.home.path.last),
            case .loaded(let before) = calendar.rows
        else { throw Unexpected() }
        try finishAWorkout()

        app.refresh()
        calendar.appear()

        guard case .loaded(let after) = calendar.rows else { throw Unexpected() }
        #expect(after != before)
    }

    /// A day picked on the open Calendar, and its one card.
    private func card(_ iso: String, on home: HomeModel) throws -> (CalendarModel, CalendarDayCard) {
        guard case .calendar(let calendar) = try #require(home.path.last) else { throw Unexpected() }
        calendar.pick(try #require(Day(iso: iso)))
        #expect(calendar.cards.count == 1)
        return (calendar, try #require(calendar.cards.first))
    }

    /// Calendar's Task 6 (10c): a done card opens the workout's Session detail, as a History row does.
    @Test func aDoneCardPushesItsSessionDetail() throws {
        let home = try app().home
        try finishAWorkout()
        home.openCalendar()
        let finished = try #require(store.history().runs.first?.workouts.first?.id)
        let (calendar, card) = try card("2026-08-17", on: home)
        #expect(card.opens)

        calendar.open(card)

        #expect(home.path.count == 2)
        guard case .sessionDetail(let detail) = try #require(home.path.last) else { throw Unexpected() }
        #expect(detail.id == finished)
    }

    /// Today's card and an upcoming one open the session's preview, titled by the date (calendar-decisions 8a).
    @Test func todaysAndAnUpcomingCardPushTheirSessionsPreview() throws {
        let home = try app().home
        home.openCalendar()
        for (iso, title, eyebrow) in [
            ("2026-08-20", "Thu, Aug 20", "Today · Thu, Aug 20"),
            ("2026-08-24", "Mon, Aug 24", "Mon, Aug 24 · Week 4 · Hypertrophy"),
        ] {
            let (calendar, card) = try card(iso, on: home)
            #expect(card.opens)

            calendar.open(card)

            guard case .session(let preview) = try #require(home.path.last) else { throw Unexpected() }
            #expect(preview.title == title)
            #expect(preview.card.title == card.title)
            // The same day, week and block as the card.
            #expect(card.eyebrow == eyebrow)
            #expect(preview.card.eyebrow == eyebrow)
            guard case .loaded = preview.plan else { throw Unexpected() }
            home.path.removeLast()
        }
    }

    /// In kilograms the preview's planned weights read in kg, a bar's 2.5 kg (units plan, U3).
    @Test func anUpcomingCardsPreviewPlansInTheWeightSetting() throws {
        let home = try app().home
        try store.setEstimatedMax(368, for: "back-squat")
        try store.setWeightUnit(.kilograms)
        home.openCalendar()
        let (calendar, card) = try card("2026-08-24", on: home)
        calendar.open(card)
        guard case .session(let preview) = try #require(home.path.last), case .loaded(let plan) = preview.plan else {
            throw Unexpected()
        }
        let amounts = plan.sections.flatMap(\.groups).flatMap { group -> [PlanRow] in
            switch group {
            case .rows(let rows): rows
            case .superset(_, let rows): rows
            }
        }.map(\.amount)
        // Week 4's Back Squat: 72.5% of 368 lb is 121.0 kg, 120 kg.
        #expect(amounts.contains("4 × 6 · 120 kg"))
        #expect(!amounts.contains { $0.hasSuffix(" lb") })
    }

    /// A missed day and a rest day open nothing (Task 6: "missed and rest have no press").
    @Test func aMissedAndARestCardOpenNothing() throws {
        let home = try app().home
        home.openCalendar()
        for (iso, title, line) in [("2026-08-10", nil, "Not logged"), ("2026-08-09", "Rest day", nil)] {
            let (calendar, card) = try card(iso, on: home)
            #expect(card.line == line)
            if let title { #expect(card.title == title) }
            #expect(!card.opens)

            calendar.open(card)

            #expect(home.path.count == 1)
        }
    }
}
