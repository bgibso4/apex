import Screens
import SwiftUI
import TestSupport
import XCTest

/// The lock-screen card's four faces, layout 5 (issue 153), each with the Dynamic Island's compact form: drawn as
/// plain views from the page's numbers, at one moment. The lock screen itself is the system's and has no picture.
final class LockScreenPictureTests: XCTestCase {
    @MainActor
    func testFaces() throws {
        try SnapshotHost.assertPictures(
            SampleGlance.faces.map { face in
                (face.name, { AnyView(LockScreenPicture(glance: face.glance, at: SampleGlance.moment)) })
            })
    }
}
