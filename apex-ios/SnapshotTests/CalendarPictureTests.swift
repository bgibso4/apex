import XCTest

/// Calendar's designed states, one picture each.
final class CalendarPictureTests: XCTestCase {
    @MainActor
    func testStates() throws {
        try SnapshotHost.assertStates(ofScreen: "calendar")
    }
}
