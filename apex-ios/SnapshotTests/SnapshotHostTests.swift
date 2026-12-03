import SwiftUI
import UIKit
import XCTest

/// The picture host's wait for what a state presents over its screen, proven with a sheet made to arrive late on
/// purpose, never by loading the Mac: on a busy Mac a picture once caught `overview.block` without its sheet.
@MainActor
final class SnapshotHostTests: XCTestCase {
    /// A screen whose sheet comes a second after it appears: longer than two of the host's reads of a still window,
    /// so a picture that does not wait for it is taken without it. The wait is a task of the view, cancelled when the
    /// view goes, so no sheet arrives in a later test.
    private struct LateSheet: View {
        @State private var isShown = false

        var body: some View {
            Color.black
                .task {
                    // try?: cancelled when the view goes, and then the sheet is not shown.
                    try? await Task.sleep(for: .seconds(1))
                    if !Task.isCancelled { isShown = true }
                }
                .sheet(isPresented: $isShown) { Color.white }
        }
    }

    private func shown(presents: Bool) throws -> UIWindow {
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        addTeardownBlock { @MainActor in SnapshotHost.tearDown(window) }
        let picture = SnapshotHost.Picture(name: "late", presents: presents) { (AnyView(LateSheet()), { false }) }
        XCTAssertNotNil(SnapshotHost.show(picture, in: window, file: #filePath, line: #line))
        return window
    }

    /// The fix: a picture listed as presenting is shown with its late sheet up and done arriving.
    func testAListedPictureWaitsForItsLateSheet() throws {
        let window = try shown(presents: true)
        let sheet = try XCTUnwrap(window.rootViewController?.presentedViewController)
        XCTAssertFalse(sheet.isBeingPresented)
    }

    /// The race the fix closes: shown without waiting for it, the same screen is ready before its sheet is.
    func testAPictureNotListedIsReadyBeforeItsLateSheet() throws {
        let window = try shown(presents: false)
        XCTAssertNil(window.rootViewController?.presentedViewController)
    }
}
