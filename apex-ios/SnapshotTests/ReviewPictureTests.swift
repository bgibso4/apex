import XCTest

/// The Program review's designed states, one picture each.
final class ReviewPictureTests: XCTestCase {
    @MainActor
    func testStates() throws {
        try SnapshotHost.assertStates(ofScreen: "review")
    }
}
