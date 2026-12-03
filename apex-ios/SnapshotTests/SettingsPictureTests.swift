import XCTest

/// Settings' designed states, one picture each.
final class SettingsPictureTests: XCTestCase {
    @MainActor
    func testStates() throws {
        try SnapshotHost.assertStates(ofScreen: "settings")
    }
}
