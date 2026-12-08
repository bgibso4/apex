#if DEBUG
    import Screens
    import SwiftUI
    import XCTest

    /// The device lab's Sheets exhibit: its list of every sheet the app opens, shortest first, as the lab shows it.
    /// The lab has no mock, so the picture is compared with its own reference only.
    final class LabSheetsPictureTests: XCTestCase {
        @MainActor
        func testList() throws {
            try SnapshotHost.assertPictures([("lab.sheets", { AnyView(NavigationStack { SheetsExhibit() }) })])
        }
    }
#endif
