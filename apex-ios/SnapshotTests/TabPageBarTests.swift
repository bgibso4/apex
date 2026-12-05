import Screens
import SwiftUI
import TestSupport
import UIKit
import XCTest

/// How wide a tab's small title goes into the bar. An item framed to the room the bar's buttons leave is sometimes
/// never put in the bar by iOS: Progress's small title was missing in 9 of 720 pictures framed to the room, and in
/// none of 480 at its own width (2026-12-04). A page with a line in its bar keeps the room, to cut a long line
/// (issue 134).
@MainActor
final class TabPageBarTests: XCTestCase {
    /// The room the bar's buttons leave on an iPhone 17: its 402 pt less `TabPage.barSide` on each side.
    private static let room: CGFloat = 250

    func testAPageWithNoLineInItsBarPutsItsTitleInAtItsOwnWidth() throws {
        let width = try XCTUnwrap(barTitleWidth(of: .progressSixMonths))
        XCTAssertLessThan(width, Self.room)
    }

    func testAPageWithALineInItsBarKeepsTheRoomToCutIt() throws {
        let width = try XCTUnwrap(barTitleWidth(of: .homeWorkoutDay))
        XCTAssertGreaterThanOrEqual(width, Self.room)
    }

    /// The width of the bar's centre item on the screen the state opens on, shown as its picture is.
    private func barTitleWidth(of state: DesignedState) throws -> CGFloat? {
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        defer { SnapshotHost.tearDown(window) }
        let picture = SnapshotHost.Picture(name: state.rawValue, presents: false) {
            (AnyView(RootScreen(model: state.appModel())), { false })
        }
        XCTAssertNotNil(SnapshotHost.show(picture, in: window, file: #filePath, line: #line))
        return Self.barTitles(in: window).first { $0.window != nil && !$0.isHidden }?.bounds.width
    }

    /// The views the navigation bars hold their centre items in.
    private static func barTitles(in view: UIView) -> [UIView] {
        (String(describing: type(of: view)) == "_UINavigationBarTitleControl" ? [view] : [])
            + view.subviews.flatMap(barTitles)
    }
}
