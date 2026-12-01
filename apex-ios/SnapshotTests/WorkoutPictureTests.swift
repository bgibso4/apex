import XCTest

/// The Workout tab's designed states, one picture each.
final class WorkoutPictureTests: XCTestCase {
    @MainActor
    func testStates() throws {
        try SnapshotHost.assertStates(ofScreen: "workout")
    }
}
