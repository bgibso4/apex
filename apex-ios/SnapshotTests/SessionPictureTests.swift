import XCTest

/// A session's preview's designed states, one picture each.
final class SessionPictureTests: XCTestCase {
    @MainActor
    func testStates() throws {
        try SnapshotHost.assertStates(ofScreen: "session")
    }
}
