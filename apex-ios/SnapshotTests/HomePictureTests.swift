import Screens
import SwiftUI
import TestSupport
import XCTest

/// Home's designed states, one picture each, and the Recovery card waiting for its first number, which the demo
/// does not draw.
final class HomePictureTests: XCTestCase {
    @MainActor
    func testStates() throws {
        try SnapshotHost.assertStates(ofScreen: "home")
    }

    /// WHOOP connected with nothing saved yet: the card is there, its numbers "–" in grey, as tall as the full card.
    @MainActor
    func testRecoveryWaiting() throws {
        try SnapshotHost.assertPictures([
            ("home.recoveryWaiting", { AnyView(RootScreen(model: DesignedState.homeRecoveryWaiting())) })
        ])
    }
}
