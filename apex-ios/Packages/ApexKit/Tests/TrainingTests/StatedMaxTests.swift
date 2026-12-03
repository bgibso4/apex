import Foundation
import Testing
import Training

/// A stated est. 1RM is yours until you next log the lift (exercise-decisions turn 54, "your number is used until
/// you next log that lift").
struct StatedMaxTests {
    private let stated = StatedMax(pounds: 320, stated: Date(timeIntervalSince1970: 1_000))

    private func set(_ id: String = "back-squat", at seconds: Double?) -> LoggedSet {
        LoggedSet(
            exerciseID: id,
            number: 1,
            values: SetValues(pounds: 315, reps: 3),
            loggedAt: seconds.map { Date(timeIntervalSince1970: $0) }
        )
    }

    @Test func withNoSetsItIsInUse() {
        #expect(stated.isInUse(of: "back-squat", after: []))
    }

    @Test func setsLoggedBeforeItLeaveItInUse() {
        #expect(stated.isInUse(of: "back-squat", after: [set(at: 999), set(at: 1_000)]))
    }

    @Test func aSetOfTheLiftLoggedAfterItTakesOver() {
        #expect(!stated.isInUse(of: "back-squat", after: [set(at: 999), set(at: 1_001)]))
    }

    @Test func anotherLiftsSetOrASetNeverTickedChangesNothing() {
        #expect(stated.isInUse(of: "back-squat", after: [set("bench-press", at: 2_000), set(at: nil)]))
    }
}
