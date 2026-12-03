import XCTest

/// The Run tab's designed states, one picture each.
final class RunPictureTests: XCTestCase {
    @MainActor
    func testStates() throws {
        try SnapshotHost.assertStates(ofScreen: "run")
    }
}
