import Core
import Foundation
import ScreenModels
import Store
import TestSupport
import Testing
import Training

/// Settings' Pain check-in in front of Home's check-in (the notifications brief, 2026-12-03): off, Home never shows
/// it; on again, the run still waiting is asked; a read of the switch that fails is the check-in's failure. Thursday
/// 20 August, the demo's run Tuesday 18 August's, as `HomeCheckInTests` has it.
struct HomeCheckInSwitchTests {
    private let store: Store
    private let today = Today("2026-08-20")

    init() throws {
        store = try Store(.inMemory)
    }

    @discardableResult
    private func logRun() throws -> LoggedRun {
        let run = LoggedRun(day: try #require(Day(iso: "2026-08-18")), meters: 5_472, seconds: 32 * 60)
        try store.saveRun(run)
        return run
    }

    private func home(storage: (any AppStorage)? = nil) -> HomeModel {
        let today = today
        return HomeModel(programs: ProgramsModel(programs: Program.samples, storage: storage ?? store) { today.day })
    }

    @Test func withPainCheckInOffThereIsNoCard() throws {
        try logRun()
        try store.setPainCheckIn(false)

        #expect(home().checkIn.card == .loaded(nil))
    }

    @Test func switchedOnAgainTheRunIsAsked() throws {
        let run = try logRun()
        try store.setPainCheckIn(false)
        try store.setPainCheckIn(true)

        guard case .loaded(let card?) = home().checkIn.card else {
            Issue.record("No check-in card")
            return
        }
        #expect(card.runID == run.id)
    }

    @Test func aFailedReadOfTheSwitchIsTheFailure() throws {
        try logRun()
        let storage = FailingStorage(store)
        storage.failsNotificationSettingsRead = true

        guard case .failed = home(storage: storage).checkIn.card else {
            Issue.record("expected the failure")
            return
        }
    }
}
