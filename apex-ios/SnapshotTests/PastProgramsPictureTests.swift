import XCTest

/// Past programs' designed states, one picture each.
final class PastProgramsPictureTests: XCTestCase {
    @MainActor
    func testStates() throws {
        try SnapshotHost.assertStates(ofScreen: "pastPrograms")
    }
}
