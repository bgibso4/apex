import Core
import ScreenModels
import Store
import Testing
import Training

/// Settings' Notifications (README "Settings"; Ben, 2026-12-03: "Yes, use Apple's notification permission"): Rest
/// timer asks Apple's permission the first time it is switched on, and reads on only while allowed; Pain check-in
/// is a stored switch (`docs/plans/2026-12-03-notifications.md`).
@MainActor struct SettingsNotificationsTests {
    private let store: Store

    init() throws {
        store = try Store(.inMemory)
    }

    private func settings(_ notifications: some Notifications, storage: (any AppStorage)? = nil) async throws
        -> SettingsModel
    {
        let today = try #require(Day(iso: "2026-08-20"))
        let home = HomeModel(programs: ProgramsModel(programs: Program.samples, storage: storage ?? store) { today })
        home.notifications = notifications
        home.openSettings()
        guard case .settings(let settings) = home.path.last else { throw NotOpened() }
        await settings.appear()
        return settings
    }

    private struct NotOpened: Error {}

    @Test func allowedAndNeverSwitchedBothReadOn() async throws {
        let model = try await settings(FakeNotifications(.allowed))

        #expect(model.restTimer)
        #expect(model.painCheckIn)
        #expect(!model.isDeclined)
    }

    /// Never asked: Rest timer reads off until it is switched on, and nothing is asked on the way in.
    @Test func undecidedReadsOffAndAsksNothing() async throws {
        let notifications = FakeNotifications(.undecided)
        let model = try await settings(notifications)

        #expect(!model.restTimer)
        #expect(!model.isDeclined)
        #expect(await notifications.asks == 0)
    }

    @Test func switchingOnAsksAndAllowedStaysOn() async throws {
        let notifications = FakeNotifications(.undecided, replies: .allowed)
        let model = try await settings(notifications)

        await model.setRestTimer(true)

        #expect(model.restTimer)
        #expect(await notifications.asks == 1)
        #expect(try store.notificationSettings().restTimer)
    }

    /// Already allowed: switching on stores it and asks nothing.
    @Test func switchingOnWhenAllowedAsksNothing() async throws {
        try store.setRestTimer(false)
        let notifications = FakeNotifications(.allowed)
        let model = try await settings(notifications)

        await model.setRestTimer(true)

        #expect(model.restTimer)
        #expect(await notifications.asks == 0)
    }

    /// Declined: the switch goes back off and the line to iOS Settings shows.
    @Test func switchingOnAndDecliningGoesBackOffWithTheLine() async throws {
        let model = try await settings(FakeNotifications(.undecided, replies: .declined))

        await model.setRestTimer(true)

        #expect(!model.restTimer)
        #expect(model.isDeclined)
    }

    /// Declined before: switching on cannot ask again (the system would not show it), so it stays off with the line.
    @Test func declinedBeforeStaysOffWithTheLine() async throws {
        let model = try await settings(FakeNotifications(.declined))
        #expect(!model.restTimer)
        #expect(model.isDeclined)

        await model.setRestTimer(true)

        #expect(!model.restTimer)
        #expect(model.isDeclined)
    }

    @Test func switchingOffIsStoredAndReadsOff() async throws {
        let model = try await settings(FakeNotifications(.allowed))

        await model.setRestTimer(false)

        #expect(!model.restTimer)
        #expect(try !store.notificationSettings().restTimer)
    }

    /// Revoked in iOS Settings: the switch reads off the next time Settings shows.
    @Test func revokedInIOSSettingsReadsOffWhenSettingsShowsAgain() async throws {
        let notifications = FakeNotifications(.allowed)
        let model = try await settings(notifications)
        #expect(model.restTimer)

        await notifications.change(to: .declined)
        await model.appear()

        #expect(!model.restTimer)
        #expect(model.isDeclined)
    }

    /// Pain check-in off is stored, asking nothing.
    @Test func painCheckInOffIsStoredAskingNothing() async throws {
        let notifications = FakeNotifications(.undecided)
        let model = try await settings(notifications)

        await model.setPainCheckIn(false)

        #expect(!model.painCheckIn)
        #expect(try !store.notificationSettings().painCheckIn)
        #expect(await notifications.asks == 0)
    }

    /// On, its morning reminder needs the permission: Apple's prompt while undecided.
    @Test func painCheckInOnAsksWhileUndecided() async throws {
        try store.setPainCheckIn(false)
        let notifications = FakeNotifications(.undecided, replies: .allowed)
        let model = try await settings(notifications)

        await model.setPainCheckIn(true)

        #expect(model.painCheckIn)
        #expect(await notifications.asks == 1)
        #expect(!model.isDeclined)
    }

    /// Declined, it is still stored on: Home's card needs no permission. The line says the reminder cannot come.
    @Test func painCheckInDeclinedIsStillOnWithTheLine() async throws {
        try store.setPainCheckIn(false)
        let model = try await settings(FakeNotifications(.undecided, replies: .declined))

        await model.setPainCheckIn(true)

        #expect(model.painCheckIn)
        #expect(try store.notificationSettings().painCheckIn)
        #expect(model.isDeclined)
    }

    /// A switch that could not be written is said, and the switch shows what is stored.
    @Test func aSwitchNotWrittenIsSaid() async throws {
        let storage = FailingStorage(store, failsWrites: true)
        let model = try await settings(FakeNotifications(.allowed), storage: storage)

        await model.setRestTimer(false)

        #expect(model.restTimer)
        #expect(model.failure != nil)
    }

    /// A read of the switches that fails is the page's failure, never the switches passed off as on.
    @Test func aFailedReadIsTheFailure() async throws {
        let storage = FailingStorage(store)
        storage.failsNotificationSettingsRead = true
        let model = try await settings(FakeNotifications(.allowed), storage: storage)

        guard case .failed = model.switches else {
            Issue.record("expected the failure, got \(model.switches)")
            return
        }
    }
}
