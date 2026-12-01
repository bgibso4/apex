import Screens
import SnapshotTesting
import SwiftUI
import TestSupport
import UIKit
import XCTest

/// The one way a picture test draws a screen.
@MainActor
enum SnapshotHost {
    /// Every pixel must be within this perceptual precision of the reference. Changing it needs Ben's OK.
    private static let perceptualPrecision: Float = 0.98

    // Computed: Snapshotting is not Sendable, so it cannot be a shared static.
    /// The library's image comparison, with `CPUImageMatch` checked first (see there for why).
    static var strategy: Snapshotting<UIImage, UIImage> {
        var strategy = Snapshotting<UIImage, UIImage>.image(perceptualPrecision: perceptualPrecision)
        let libraryDiff = strategy.diffing.diffV2
        strategy.diffing.diffV2 = { old, new in
            CPUImageMatch.matches(old, new, perceptualPrecision: perceptualPrecision) ? nil : libraryDiff(old, new)
        }
        return strategy
    }

    /// The window as the screen shows it, with what is presented over its root: a sheet is in the window, not in
    /// the root controller's view, so a picture of that view alone would leave it out.
    /// A window that was not drawn whole fails: a picture of part of a screen must never become a reference.
    private static func picture(of window: UIWindow, file: StaticString, line: UInt) -> UIImage {
        UIGraphicsImageRenderer(bounds: window.bounds).image { _ in
            if !window.drawHierarchy(in: window.bounds, afterScreenUpdates: true) {
                XCTFail("The window was not drawn whole", file: file, line: line)
            }
        }
    }

    /// Draws the app in every designed state of `screen` and compares each picture with its reference, which is
    /// named for the state. Each state gets a new window in the host app's scene, on the pinned simulator (an
    /// iPhone 17, see the Makefile), so the size, the safe areas and the glass are the real ones. A screen with no
    /// designed state fails, and so does a host app with animations on.
    static func assertStates(ofScreen screen: String, file: StaticString = #filePath, line: UInt = #line) throws {
        // An animation still running when the picture is taken makes it depend on timing, and one that moves no
        // frame (a fade, a rolling number) gets past `settle`.
        guard !UIView.areAnimationsEnabled else {
            XCTFail(
                "Pictures need animations off: the Apex scheme's test action passes -UITest", file: file, line: line)
            return
        }
        let states = DesignedState.allCases.filter { $0.screen == screen }
        if states.isEmpty {
            XCTFail("No designed state belongs to the screen \"\(screen)\"", file: file, line: line)
        }
        guard let scene = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }).first else {
            throw MissingWindowScene()
        }
        for state in states {
            assert(RootScreen(model: state.appModel()), in: scene, named: state.rawValue, file: file, line: line)
        }
    }

    /// Draws each view on the screen and compares its picture with its reference, named as given: what the app
    /// draws outside a screen, from a fixture (the lock-screen card's faces). Named like a state's, so the time
    /// limit counts each.
    static func assertPictures(
        _ pictures: [(name: String, view: AnyView)], file: StaticString = #filePath, line: UInt = #line
    ) throws {
        guard !UIView.areAnimationsEnabled else {
            XCTFail(
                "Pictures need animations off: the Apex scheme's test action passes -UITest", file: file, line: line)
            return
        }
        guard let scene = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }).first else {
            throw MissingWindowScene()
        }
        for picture in pictures {
            assert(picture.view, in: scene, named: picture.name, file: file, line: line)
        }
    }

    /// `view` in a new window in the host app's scene, its picture compared with the reference named `name`.
    private static func assert(
        _ view: some View, in scene: UIWindowScene, named name: String, file: StaticString, line: UInt
    ) {
        let window = UIWindow(windowScene: scene)
        defer {
            // Torn down, so windows do not pile up across states. A sheet the state had open is closed first.
            window.rootViewController?.dismiss(animated: false)
            window.rootViewController = nil
            window.isHidden = true
        }
        window.rootViewController = UIHostingController(rootView: view)
        window.makeKeyAndVisible()
        settle(window)
        assertSnapshot(
            of: picture(of: window, file: file, line: line),
            as: strategy,
            named: name,
            file: file,
            testName: "state",
            line: line
        )
    }
}

extension SnapshotHost {
    /// How far apart two reads of the window's frames are, and how long they may go on differing.
    private static let stillInterval: TimeInterval = 0.25
    private static let stillTimeout: TimeInterval = 5

    /// Runs the main run loop until two reads of every view's frame in a row match: layout and the first commits
    /// are done. Frames, not draws: filing-cabinet found that drawing the window to compare changed how the glass
    /// settled.
    private static func settle(_ window: UIWindow) {
        let deadline = Date(timeIntervalSinceNow: stillTimeout)
        var last = frames(in: window, of: window)
        while Date.now < deadline {
            RunLoop.main.run(until: Date(timeIntervalSinceNow: stillInterval))
            let next = frames(in: window, of: window)
            if next == last { return }
            last = next
        }
    }

    private static func frames(in window: UIWindow, of view: UIView) -> [CGRect] {
        [view.convert(view.bounds, to: window)] + view.subviews.flatMap { frames(in: window, of: $0) }
    }
}

/// The app-hosted test found no window scene in its host app.
struct MissingWindowScene: Error {}
