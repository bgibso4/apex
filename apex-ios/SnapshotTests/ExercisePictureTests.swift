import XCTest

/// Exercise detail's designed states, one picture each.
final class ExercisePictureTests: XCTestCase {
    @MainActor
    func testStates() throws {
        try SnapshotHost.assertStates(ofScreen: "exercise")
    }
}
