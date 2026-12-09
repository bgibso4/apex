import XCTest

/// The Backup screens' designed states, one picture each: the Backup page, after a restore, one copy, Welcome back.
final class BackupPictureTests: XCTestCase {
    @MainActor
    func testStates() throws {
        try SnapshotHost.assertStates(ofScreen: "backup")
    }
}
