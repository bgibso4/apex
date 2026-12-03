import UIKit
import XCTest

/// The picture host's wait for what a state presents over its screen, proven with a presentation made late on
/// purpose, never by loading the Mac: on a busy Mac a picture once caught `overview.block` without its sheet.
@MainActor
final class SnapshotHostTests: XCTestCase {
    /// Longer than two of `settle`'s reads, so a settle that does not wait returns before it.
    private static let lateBy: TimeInterval = 1

    private func windowPresentingLate() throws -> UIWindow {
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        let root = UIViewController()
        window.rootViewController = root
        window.makeKeyAndVisible()
        DispatchQueue.main.asyncAfter(deadline: .now() + Self.lateBy) {
            root.present(UIViewController(), animated: false)
        }
        addTeardownBlock { @MainActor in
            root.dismiss(animated: false)
            window.isHidden = true
        }
        return window
    }

    /// The race: a settle that only waits for still frames is done before the late sheet is up.
    func testASettleThatDoesNotWaitMissesALateSheet() throws {
        let window = try windowPresentingLate()
        SnapshotHost.settle(window)
        XCTAssertNil(window.rootViewController?.presentedViewController)
    }

    /// The fix: waiting until presented returns with the sheet in place.
    func testASettleUntilPresentedWaitsForALateSheet() throws {
        let window = try windowPresentingLate()
        XCTAssertTrue(SnapshotHost.settle(window, untilPresented: true))
        let presented = try XCTUnwrap(window.rootViewController?.presentedViewController)
        XCTAssertFalse(presented.isBeingPresented)
    }
}
