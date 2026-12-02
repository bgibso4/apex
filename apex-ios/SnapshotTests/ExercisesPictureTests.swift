import XCTest

/// All exercises' designed states, one picture each.
final class ExercisesPictureTests: XCTestCase {
    @MainActor
    func testStates() throws {
        try SnapshotHost.assertStates(ofScreen: "exercises")
    }
}
