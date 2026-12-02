import XCTest

/// History's designed states, one picture each.
final class HistoryPictureTests: XCTestCase {
    @MainActor
    func testStates() throws {
        try SnapshotHost.assertStates(ofScreen: "history")
    }
}
