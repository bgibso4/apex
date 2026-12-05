import Core
import Foundation
import ScreenModels
import Store
import Synchronization
import TestSupport
import Testing
import Training

/// Session detail's runs (Session Detail Demo `:22`; the README's last "Data rules" bullet): That day lists the runs
/// of the workout's day, one row each, when this workout is the day's first; with no recovery it still shows, its
/// thirds in dashes (10b). Upper Strength · Heavy Pull, done Thursday 2026-08-20 at 2 pm (GMT).
struct SessionDetailCardioTests {
    private let fixture: LiveFixture

    init() throws {
        fixture = try LiveFixture()
    }

    private static func day(_ iso: String) throws -> Day { try #require(Day(iso: iso)) }

    /// `miles` in `minutes` on `iso`.
    private func ran(_ miles: Double = 3.1, in minutes: Int = 28, on iso: String = "2026-08-20") throws {
        try fixture.store.saveRun(
            LoggedRun(day: try Self.day(iso), meters: Measures.meters(miles, in: .miles), seconds: minutes * 60))
    }

    private func page(_ id: UUID, recovery: (any RecoverySource)? = nil) throws -> SessionDetailPage {
        try LiveFixture.page(of: fixture.sessionDetail(id, recovery: recovery))
    }

    @Test func aRunThatDayIsItsRow() throws {
        let id = try fixture.finishedSession()
        try ran()

        let page = try page(id, recovery: SampleRecovery())

        #expect(page.cardio.map(\.kind) == ["Run"])
        #expect(page.cardio.map(\.detail) == ["3.1 mi · 28 min"])
        #expect(page.thatDay?.recovery == "78%")
    }

    /// Two runs that day, in the order logged. The fixture's store stamps each write with the real clock, to the
    /// millisecond, so two saves can share an instant: this store's clock ticks a minute a write instead.
    @Test func twoRunsAreTwoRowsInTheOrderLogged() throws {
        let tick = Mutex(fixture.clock.now)
        let store = try Store(
            .inMemory,
            now: {
                tick.withLock {
                    $0 += 60; return $0
                }
            })
        try store.startRun(of: "pillars", on: try Self.day("2026-08-03"))
        let start = fixture.clock.now
        try store.startWorkout(week: 3, sessionID: "upper-strength-heavy-pull", at: start, in: .gmt)
        try store.logSet(
            exerciseID: "weighted-pull-up", number: 1, values: SetValues(pounds: 45, reps: 5), at: start, in: .gmt)
        let id = try #require(try store.openWorkout()?.id)
        try store.finishWorkout(at: start.addingTimeInterval(3_600))
        let day = try Self.day("2026-08-20")
        try store.saveRun(LoggedRun(day: day, meters: Measures.meters(3.1, in: .miles), seconds: 28 * 60))
        try store.saveRun(LoggedRun(day: day, meters: Measures.meters(2, in: .miles), seconds: 20 * 60))

        let page = try LiveFixture.page(of: SessionDetailModel(id: id, storage: store, programs: Program.samples))

        #expect(page.cardio.map(\.detail) == ["3.1 mi · 28 min", "2.0 mi · 20 min"])
    }

    @Test func aRunAnotherDayIsNotItsRow() throws {
        let id = try fixture.finishedSession()
        try ran(on: "2026-08-19")

        #expect(try page(id).cardio.isEmpty)
        #expect(try page(id).thatDay == nil)
    }

    /// The day's second workout: the run goes with the first, so this page shows none.
    @Test func theDaysSecondWorkoutHasNoRun() throws {
        let first = try fixture.finishedSession()
        let evening = fixture.clock.now.addingTimeInterval(4 * 3_600)
        try fixture.store.startWorkout(week: 3, sessionID: "lower-strength-squat", at: evening, in: .gmt)
        let second = try #require(try fixture.store.openWorkout()?.id)
        try fixture.store.finishWorkout(at: evening.addingTimeInterval(3_600))
        try ran()

        #expect(try page(first).cardio.count == 1)
        #expect(try page(second).cardio.isEmpty)
    }

    /// No recovery source, a run: the card shows, its thirds in dashes (10b), and the run's row.
    @Test func noRecoveryAndARunIsDashesAndTheRow() throws {
        let id = try fixture.finishedSession()
        try ran()

        let page = try page(id)

        let thatDay = try #require(page.thatDay)
        #expect([thatDay.recovery, thatDay.sleep, thatDay.strain] == ["—", "—", "—"])
        #expect(page.cardio.count == 1)
    }

    @Test func inKilometresTheRowIsInKilometres() throws {
        let id = try fixture.finishedSession()
        try fixture.store.setDistanceUnit(.kilometers)
        try ran(3.1)

        #expect(try page(id).cardio.map(\.detail) == ["5.0 km · 28 min"])
    }

    /// A day with no run reads nothing more: History's read, which would fail, is never made.
    @Test func noRunThatDayReadsNoHistory() throws {
        let id = try fixture.finishedSession()
        let storage = FailingStorage(fixture.store)
        storage.failsHistoryRead = true

        let model = SessionDetailModel(id: id, storage: storage, programs: Program.samples)

        #expect(try LiveFixture.page(of: model).cardio.isEmpty)
    }

    @Test func aRunAndAFailedHistoryReadIsTheFailure() throws {
        let id = try fixture.finishedSession()
        try ran()
        let storage = FailingStorage(fixture.store)
        storage.failsHistoryRead = true

        let model = SessionDetailModel(id: id, storage: storage, programs: Program.samples)

        guard case .failed = model.page else {
            Issue.record("expected the page to fail, got \(model.page)")
            return
        }
    }

    @Test func aFailedRunsReadIsTheFailure() throws {
        let id = try fixture.finishedSession()
        let storage = FailingStorage(fixture.store)
        storage.failsRunsRead = true

        let model = SessionDetailModel(id: id, storage: storage, programs: Program.samples)

        guard case .failed = model.page else {
            Issue.record("expected the page to fail, got \(model.page)")
            return
        }
    }
}
