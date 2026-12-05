import Core
import Foundation
import ScreenModels
import Store
import Synchronization
import Testing
import Training

/// Calendar's runs (Calendar Demo `:52`, `:66`, `:71`, `:234`, `:286`; the README's last "Data rules" bullet): the dot
/// under a day with a run, whatever its mark, and the run's line on the day's card: a done day's first card, else the
/// day's one card. Pillars from Sunday, Aug 2 2026 (Saturday rest), today Thursday, Aug 20.
struct CalendarCardioTests {
    private struct Unexpected: Error {}

    private static let zone = TimeZone(identifier: "America/Chicago") ?? .gmt
    private static let power = "athletic-power-conditioning"
    private static let heavyPull = "upper-strength-heavy-pull"
    private let store: Store

    init() throws {
        store = try Store(.inMemory)
        try store.startRun(of: "pillars", on: try Self.day("2026-08-02"))
    }

    private static func day(_ iso: String) throws -> Day { try #require(Day(iso: iso)) }

    private func done(_ session: String, week: Int, on iso: String, hour: Int = 7) throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = Self.zone
        let parts = iso.split(separator: "-").compactMap { Int($0) }
        let start = try #require(
            calendar.date(from: DateComponents(year: parts[0], month: parts[1], day: parts[2], hour: hour)))
        try store.startWorkout(week: week, sessionID: session, at: start, in: Self.zone)
        try store.finishWorkout(at: start.addingTimeInterval(3_600))
    }

    /// 3.1 mi in 28 min on `iso`.
    private func ran(on iso: String) throws {
        try store.saveRun(
            LoggedRun(day: try Self.day(iso), meters: Measures.meters(3.1, in: .miles), seconds: 28 * 60))
    }

    private func calendar(storage: (any AppStorage)? = nil) throws -> CalendarModel {
        let today = try Self.day("2026-08-20")
        return ProgramsModel(programs: Program.builtIn, storage: storage ?? store, today: { today }).calendar()
    }

    private func cell(_ iso: String, in model: CalendarModel) throws -> CalendarDay {
        guard case .loaded(let rows) = model.rows else { throw Unexpected() }
        let day = try Self.day(iso)
        let cells = rows.flatMap { row -> [CalendarDay] in
            if case .week(let week) = row { week.compactMap(\.self) } else { [] }
        }
        return try #require(cells.first { $0.day == day })
    }

    @Test func aDayWithARunHasTheDotWhateverItsMark() throws {
        try done(Self.power, week: 3, on: "2026-08-16")
        try ran(on: "2026-08-16")
        try ran(on: "2026-08-08")
        try ran(on: "2026-08-20")
        let model = try calendar()

        #expect(try cell("2026-08-16", in: model).hasCardio)
        #expect(try cell("2026-08-16", in: model).mark == .done)
        #expect(try cell("2026-08-08", in: model).hasCardio)
        #expect(try cell("2026-08-20", in: model).hasCardio)
        #expect(try !cell("2026-08-15", in: model).hasCardio)
    }

    @Test func aDoneDaysCardSaysItsRun() throws {
        try done(Self.power, week: 3, on: "2026-08-16")
        try ran(on: "2026-08-16")
        let model = try calendar()
        model.pick(try Self.day("2026-08-16"))

        #expect(model.cards.count == 1)
        #expect(model.cards[0].cardio.map(\.kind) == ["Run"])
        #expect(model.cards[0].cardio.map(\.detail) == ["3.1 mi · 28 min"])
    }

    @Test func onADayOfTwoWorkoutsOnlyTheFirstCardSaysTheRun() throws {
        try done(Self.power, week: 3, on: "2026-08-16", hour: 7)
        try done(Self.heavyPull, week: 3, on: "2026-08-16", hour: 17)
        try ran(on: "2026-08-16")
        let model = try calendar()
        model.pick(try Self.day("2026-08-16"))

        #expect(model.cards.map(\.cardio.count) == [1, 0])
        #expect(model.cards[1].eyebrow == "Same day")
    }

    @Test func aRestDayWithARunIsTheRestCardWithItsRun() throws {
        try ran(on: "2026-08-08")
        let model = try calendar()
        model.pick(try Self.day("2026-08-08"))

        #expect(model.cards.count == 1)
        #expect(model.cards[0].title == "Rest day")
        #expect(model.cards[0].line == nil)
        #expect(model.cards[0].cardio.map(\.detail) == ["3.1 mi · 28 min"])
        #expect(model.cards[0].recovery == nil)
        #expect(!model.cards[0].opens)
    }

    /// Two runs on a rest day: oldest first, as a done day's card lists them. The store's clock ticks a minute a
    /// write, so the two are never logged at the same instant.
    @Test func aRestDaysRunsAreInTheOrderLogged() throws {
        let tick = Mutex(Date(timeIntervalSince1970: 1_786_000_000))
        let store = try Store(
            .inMemory,
            now: {
                tick.withLock {
                    $0 += 60; return $0
                }
            })
        try store.startRun(of: "pillars", on: try Self.day("2026-08-02"))
        try store.saveRun(
            LoggedRun(day: try Self.day("2026-08-08"), meters: Measures.meters(3.1, in: .miles), seconds: 28 * 60))
        try store.saveRun(
            LoggedRun(day: try Self.day("2026-08-08"), meters: Measures.meters(2, in: .miles), seconds: 20 * 60))
        let model = try calendar(storage: store)
        model.pick(try Self.day("2026-08-08"))

        #expect(model.cards[0].cardio.map(\.detail) == ["3.1 mi · 28 min", "2.0 mi · 20 min"])
    }

    @Test func aDayWithNoRunHasNoDotAndNoLine() throws {
        try done(Self.power, week: 3, on: "2026-08-16")
        let model = try calendar()
        model.pick(try Self.day("2026-08-16"))

        #expect(try !cell("2026-08-16", in: model).hasCardio)
        #expect(model.cards[0].cardio.isEmpty)
    }

    @Test func aRunBeforeAnyWorkoutCanBeReached() throws {
        try ran(on: "2026-06-10")
        let model = try calendar()
        model.previous()
        model.previous()

        #expect(model.title == "June 2026")
        #expect(!model.canGoBack)
        #expect(try cell("2026-06-10", in: model).hasCardio)
    }

    @Test func aFailedRunsReadIsTheFailure() throws {
        let storage = FailingStorage(store)
        storage.failsRunsRead = true
        guard case .failed = try calendar(storage: storage).rows else { throw Unexpected() }
    }
}
