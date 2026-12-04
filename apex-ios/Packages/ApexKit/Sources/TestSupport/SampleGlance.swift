import Foundation
import ScreenModels

/// The lock-screen card's four faces as the page Ben chose layout 5 on draws them (issue 153;
/// docs/decisions/2026-12-01-lock-screen/page.html): Lower Strength · Squat at 42:10, Back Squat's set 3 of 4 at
/// 245 lb × 8. The page's numbers, never Ben's. Each face is drawn at `moment`.
public enum SampleGlance {
    /// The moment every face is drawn at.
    public static let moment = Date(timeIntervalSince1970: 1_787_234_400)

    /// Resting: 1:42 left.
    public static let resting = glance(restEndsAt: moment.addingTimeInterval(102))
    /// A set: no rest running, the weight to lift.
    public static let set = glance(restEndsAt: nil)
    /// The rest over 0:23 ago.
    public static let restOver = glance(restEndsAt: moment.addingTimeInterval(-23))
    /// Every set logged.
    public static let allLogged = WorkoutGlance(
        session: session, startedAt: startedAt, exercise: nil, restEndsAt: moment.addingTimeInterval(-23))

    /// Every face, by the name its picture has.
    public static let faces: [(name: String, glance: WorkoutGlance)] = [
        ("card.resting", resting), ("card.set", set), ("card.restOver", restOver), ("card.allLogged", allLogged),
    ]

    private static let session = "Lower Strength · Squat"
    /// 42:10 before `moment`.
    private static let startedAt = moment.addingTimeInterval(-(42 * 60 + 10))

    private static func glance(restEndsAt: Date?) -> WorkoutGlance {
        WorkoutGlance(
            session: session,
            startedAt: startedAt,
            exercise: WorkoutGlance.Current(
                exerciseID: "back-squat",
                name: "Back Squat",
                set: 3,
                sets: 4,
                words: "245 lb × 8",
                big: "245",
                dots: [.done, .done, .next, .toCome],
                logButton: "Log set 3 · 245 × 8"
            ),
            restEndsAt: restEndsAt
        )
    }
}
