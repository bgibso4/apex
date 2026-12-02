import XCTest

/// The Program summary's designed states, one picture each.
final class SummaryPictureTests: XCTestCase {
    @MainActor
    func testStates() throws {
        try SnapshotHost.assertStates(ofScreen: "summary")
    }
}
