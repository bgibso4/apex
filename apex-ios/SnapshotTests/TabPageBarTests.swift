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
    /// What the bar's buttons keep on each side: `TabPage.barSide`.
    private static let barSide: CGFloat = 76

    func testAPageWithNoLineInItsBarPutsItsTitleInAtItsOwnWidth() throws {
        let (width, room) = try barTitleWidth(of: .progressSixMonths)
        XCTAssertLessThan(width, room)
    }

    func testAPageWithALineInItsBarKeepsTheRoomToCutIt() throws {
        // Home can still, rarely, be shown without its small title (docs/areas/pushed-screens-and-motion.md):
        // then this fails finding none, never on its width.
        let (width, room) = try barTitleWidth(of: .homeWorkoutDay)
        XCTAssertGreaterThanOrEqual(width, room)
    }

    /// The width of the bar's centre item on the screen the state opens on, shown as its picture is, and the room
    /// the bar's buttons leave on that screen.
    private func barTitleWidth(of state: DesignedState) throws -> (width: CGFloat, room: CGFloat) {
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        defer { SnapshotHost.tearDown(window) }
        let picture = SnapshotHost.Picture(name: state.rawValue, presents: false) {
            (AnyView(RootScreen(model: state.appModel())), { false })
        }
        XCTAssertNotNil(SnapshotHost.show(picture, in: window, file: #filePath, line: #line))
        let shown = Self.barTitles(in: window).filter { $0.window != nil && !$0.isHidden }
        XCTAssertEqual(shown.count, 1, "one bar title on the screen")
        let title = try XCTUnwrap(shown.first)
        return (title.bounds.width, window.bounds.width - 2 * Self.barSide)
    }

    /// The views the navigation bars hold their centre items in.
    private static func barTitles(in view: UIView) -> [UIView] {
        (String(describing: type(of: view)) == "_UINavigationBarTitleControl" ? [view] : [])
            + view.subviews.flatMap(barTitles)
    }
}
