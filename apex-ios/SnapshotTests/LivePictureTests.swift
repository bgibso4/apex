import XCTest

/// The live workout's designed states, one picture each.
final class LivePictureTests: XCTestCase {
    @MainActor
    func testStates() throws {
        try SnapshotHost.assertStates(ofScreen: "live")
    }
}
