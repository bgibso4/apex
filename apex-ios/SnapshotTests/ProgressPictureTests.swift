import XCTest

/// Progress's designed states, one picture each.
final class ProgressPictureTests: XCTestCase {
    @MainActor
    func testStates() throws {
        try SnapshotHost.assertStates(ofScreen: "progress")
    }
}
