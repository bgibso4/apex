import XCTest

/// The program preview's designed states, one picture each.
final class PreviewPictureTests: XCTestCase {
    @MainActor
    func testStates() throws {
        try SnapshotHost.assertStates(ofScreen: "preview")
    }
}
