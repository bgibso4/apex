#if DEBUG
    import Screens
    import SwiftUI
    import TestSupport
    import XCTest

    /// The device lab's Swap list switch (`SwapListSetting`, a trial until Ben picks): the exhibit as it opens, on Flat
    /// rows, and Swap's sheet as it opens (`live.swap`) with the switch on Cards. The lab has no mock, so each is
    /// compared with its own reference only; `live.swap`'s own picture stays on flat rows (`LivePictureTests`).
    final class LabSwapListPictureTests: XCTestCase {
        override func setUp() {
            SwapListSetting.drawsCards(false)
        }

        override func tearDown() {
            SwapListSetting.drawsCards(false)
        }

        @MainActor
        func testSwitch() throws {
            try SnapshotHost.assertPictures([("lab.swapList", { AnyView(NavigationStack { SwapListExhibit() }) })])
        }

        @MainActor
        func testSwapWithCards() throws {
            SwapListSetting.drawsCards(true)
            try SnapshotHost.assertState(.liveSwap, named: "lab.swapCards")
        }
    }
#endif
