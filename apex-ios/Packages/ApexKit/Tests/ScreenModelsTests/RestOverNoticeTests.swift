import Foundation
import ScreenModels
import Testing

/// The banner when a rest ends (issue 153, 1c): "Rest over", the next set under it, at the rest's end. One per
/// rest, so a glance with no rest, or no set left, has none.
struct RestOverNoticeTests {
    private let ends = Date(timeIntervalSince1970: 1_000)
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

    @Test func aRestHasItsBannerAtItsEnd() throws {
        let glance = WorkoutGlance(session: "Lower", startedAt: .distantPast, exercise: squat, restEndsAt: ends)

        let notice = try #require(Notice(restOver: glance))

        #expect(notice.title == "Rest over")
        #expect(notice.body == "Back Squat · set 3 · 245 lb × 8")
        #expect(notice.firesAt == ends)
    }

    @Test func noRestHasNoBanner() {
        let glance = WorkoutGlance(session: "Lower", startedAt: .distantPast, exercise: squat, restEndsAt: nil)

        #expect(Notice(restOver: glance) == nil)
    }

    @Test func noSetLeftHasNoBanner() {
        let glance = WorkoutGlance(session: "Lower", startedAt: .distantPast, exercise: nil, restEndsAt: ends)

        #expect(Notice(restOver: glance) == nil)
    }

    /// Several plugs are told the same, in order: the card and the banner.
    @Test func aGroupTellsEachPlug() {
        let card = PresenceRecorder()
        let banner = PresenceRecorder()
        let group = PresenceGroup([card, banner])
        let glance = WorkoutGlance(session: "Lower", startedAt: .distantPast, exercise: squat, restEndsAt: ends)

        group.show(glance)
        group.end()

        #expect(card.events == [.show(glance), .end])
        #expect(banner.events == [.show(glance), .end])
    }
}
