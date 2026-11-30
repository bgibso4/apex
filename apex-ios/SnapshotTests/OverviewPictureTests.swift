import XCTest

/// The program overview's designed states, one picture each.
final class OverviewPictureTests: XCTestCase {
    @MainActor
    func testStates() throws {
        try SnapshotHost.assertStates(ofScreen: "overview")
    }
}
