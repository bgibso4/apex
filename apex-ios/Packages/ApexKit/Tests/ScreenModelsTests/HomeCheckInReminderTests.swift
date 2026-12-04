import Core
import Foundation
import ScreenModels
import Store
import TestSupport
import Testing
import Training

/// The check-in's reminder (plan 2026-12-03-run-check-in, part 2): at 8:00 in the phone's zone the morning after the
/// newest run's day, while its Pain after is not given and Settings' Pain check-in is on, when that morning is still
/// ahead. Home asks for it after every read. It is Thursday 20 August, 07:52 GMT, as the demo's clock reads.
@MainActor struct HomeCheckInReminderTests {
    private let store: Store
    private static let thursday = Date(timeIntervalSince1970: 1_787_212_320)  // 2026-08-20T07:52:00Z
    private let notifications = FakeNotifications()

    init() throws {
        store = try Store(.inMemory)
    }

    @discardableResult
    private func logRun(on day: String, painAfter: Int? = nil) throws -> LoggedRun {
        let run = LoggedRun(
            day: try #require(Day(iso: day)),
            meters: Measures.meters(3.4, in: .miles),
            seconds: 32 * 60,
            painAfter: painAfter
        )
        try store.saveRun(run)
        return run
    }

    /// Home on Thursday morning in `zone`, the fake's notifications set.
    private func home(zone: TimeZone = .gmt) async -> HomeModel {
        let programs = ProgramsModel(
            programs: Program.samples,
            storage: store,
            today: { Day(Self.thursday, in: zone) },
            now: { Self.thursday },
            zone: { zone }
        )
        let home = HomeModel(programs: programs)
        home.notifications = notifications
        await home.reminded()
        return home
    }

    private func reminder(zone: TimeZone = .gmt) async -> Notice? {
        _ = await home(zone: zone)
        return await notifications.scheduled[.painCheckIn]
    }

    private func moment(_ iso: String) throws -> Date {
        try Date(iso, strategy: .iso8601)
    }

    @Test func yesterdaysRunIsRemindedAtEightThisMorning() async throws {
        try logRun(on: "2026-08-19")

        let notice = try #require(await reminder())

        #expect(notice.firesAt == (try moment("2026-08-20T08:00:00Z")))
        #expect(notice.title == "How’s the pain today?")
        #expect(notice.body == "Rate Wed’s 3.4 mi run.")
    }

    @Test func todaysRunIsRemindedTomorrowMorning() async throws {
        try logRun(on: "2026-08-20")

        #expect(await reminder()?.firesAt == (try moment("2026-08-21T08:00:00Z")))
    }

    @Test func eightIsInThePhonesZone() async throws {
        try logRun(on: "2026-08-20")
        let newYork = try #require(TimeZone(identifier: "America/New_York"))

        // Thursday 03:52 in New York: its run of Thursday, reminded Friday 08:00 EDT.
        #expect(await reminder(zone: newYork)?.firesAt == (try moment("2026-08-21T12:00:00Z")))
    }

    @Test func aMorningAlreadyPastIsNotReminded() async throws {
        try logRun(on: "2026-08-18")

        #expect(await reminder() == nil)
    }

    @Test func anAnsweredRunIsNotReminded() async throws {
        try logRun(on: "2026-08-20", painAfter: 2)

        #expect(await reminder() == nil)
    }

    @Test func withPainCheckInOffNothingIsReminded() async throws {
        try logRun(on: "2026-08-20")
        try store.setPainCheckIn(false)

        #expect(await reminder() == nil)
    }

    @Test func onlyTheNewestRunIsReminded() async throws {
        try logRun(on: "2026-08-20", painAfter: 1)
        try logRun(on: "2026-08-19")

        #expect(await reminder() == nil)
    }

    /// Deleted after it was scheduled: the next read takes it away.
    @Test func deletingTheRunTakesItAway() async throws {
        let run = try logRun(on: "2026-08-20")
        let home = await home()

        try store.deleteRun(run.id)
        home.refresh()
        await home.reminded()

        #expect(await notifications.scheduled[.painCheckIn] == nil)
    }

    /// Pain check-in switched off after it was scheduled: the next read takes it away.
    @Test func switchingPainCheckInOffTakesItAway() async throws {
        try logRun(on: "2026-08-20")
        let home = await home()
        #expect(await notifications.scheduled[.painCheckIn] != nil)

        try store.setPainCheckIn(false)
        home.refresh()
        await home.reminded()

        #expect(await notifications.scheduled[.painCheckIn] == nil)
    }

    /// Answered after it was scheduled: the next read takes it away.
    @Test func answeringTakesItAway() async throws {
        var run = try logRun(on: "2026-08-20")
        let home = await home()
        #expect(await notifications.scheduled[.painCheckIn] != nil)

        run.painAfter = 3
        try store.saveRun(run)
        home.refresh()
        await home.reminded()

        #expect(await notifications.scheduled[.painCheckIn] == nil)
    }
}
