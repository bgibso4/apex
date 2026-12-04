import Foundation
import ScreenModels
import Testing

/// The workout's notifications through the gateway (`NoticePresence`): the rest-over banner (issue 153, 1c) and the
/// two-hour alert (issue 283; Ben, 2026-12-03: "send a notification in the app if the activity is longer than 2
/// hours").
@MainActor struct NoticePresenceTests {
    private let started = Date(timeIntervalSince1970: 1_787_212_320)
    private let squat = WorkoutGlance.Current(
        exerciseID: "back-squat",
        name: "Back Squat",
        set: 3,
        sets: 4,
        words: "245 lb × 8",
        big: "245",
        dots: [.done, .done, .next, .toCome],
        logButton: nil
    )

    private func glance(restEndsAt: Date? = nil) -> WorkoutGlance {
        WorkoutGlance(session: "Lower", startedAt: started, exercise: squat, restEndsAt: restEndsAt)
    }

    @Test func theLongWorkoutAlertComesTwoHoursAfterTheStart() {
        let notice = Notice(longWorkout: glance())

        #expect(notice.title == "Still training?")
        #expect(notice.body == "Lower has been open for two hours.")
        #expect(notice.firesAt == started.addingTimeInterval(2 * 60 * 60))
    }

    @Test func aWorkoutAsksForItsAlertOnceAndItsEndTakesItAway() async {
        let notifications = FakeNotifications()
        let alert = NoticePresence.longWorkout(notifications)

        alert.show(glance())
        alert.show(glance(restEndsAt: started.addingTimeInterval(600)))
        await alert.settled()
        #expect(await notifications.scheduled[.longWorkout] == Notice(longWorkout: glance()))
        #expect(await notifications.replaced.count == 1)

        alert.end()
        await alert.settled()
        #expect(await notifications.scheduled[.longWorkout] == nil)
    }

    @Test func aRestAsksForItsBannerAndNoRestTakesItAway() async throws {
        let notifications = FakeNotifications()
        let banner = NoticePresence.restOver(notifications)
        let resting = glance(restEndsAt: started.addingTimeInterval(90))

        banner.show(resting)
        await banner.settled()
        #expect(await notifications.scheduled[.restOver] == Notice(restOver: resting))

        banner.show(glance())
        await banner.settled()
        #expect(await notifications.scheduled[.restOver] == nil)
    }

    @Test func eachKindIsItsOwn() async {
        let notifications = FakeNotifications()
        let banner = NoticePresence.restOver(notifications)
        let alert = NoticePresence.longWorkout(notifications)

        alert.show(glance())
        banner.show(glance())
        await alert.settled()
        await banner.settled()

        #expect(await notifications.scheduled[.longWorkout] != nil)
    }
}
