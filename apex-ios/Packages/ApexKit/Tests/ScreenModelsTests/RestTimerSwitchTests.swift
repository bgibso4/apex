import Foundation
import ScreenModels
import Store
import Testing

/// Settings' Rest timer (README "Settings": "when a rest ends with APEX closed"): the rest-over banner is told about
/// a rest only while the switch is on, and taken away when it is off.
@MainActor struct RestTimerSwitchTests {
    private let store: Store
    private let banner = PresenceRecorder()
    private let glance = WorkoutGlance(
        session: "Lower", startedAt: .distantPast, exercise: nil, restEndsAt: Date(timeIntervalSince1970: 0))

    init() throws {
        store = try Store(.inMemory)
    }

    @Test func onTheBannerIsToldOfTheRest() {
        RestTimerSwitch(banner: banner, settings: store).show(glance)

        #expect(banner.events == [.show(glance)])
    }

    @Test func offTheBannerIsTakenAwayAndToldNothing() throws {
        try store.setRestTimer(false)

        RestTimerSwitch(banner: banner, settings: store).show(glance)

        #expect(banner.events == [.end])
    }

    /// A read that fails sends no banner: a notification he may have switched off is never sent on a guess.
    @Test func aFailedReadSendsNoBanner() {
        let storage = FailingStorage(store)
        storage.failsNotificationSettingsRead = true

        RestTimerSwitch(banner: banner, settings: storage).show(glance)

        #expect(banner.events == [.end])
    }

    @Test func theWorkoutEndingEndsTheBanner() {
        RestTimerSwitch(banner: banner, settings: store).end()

        #expect(banner.events == [.end])
    }
}
