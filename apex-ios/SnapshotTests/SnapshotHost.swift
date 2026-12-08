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
    static let perceptualPrecision: Float = 0.975  // delta E 2.5: Ben, 2026-12-03, issue 256 (`CPUImageMatch`)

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
    static func picture(of window: UIWindow, file: StaticString, line: UInt) -> UIImage {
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
        let states = DesignedState.allCases.filter { $0.screen == screen }
        if states.isEmpty {
            XCTFail("No designed state belongs to the screen \"\(screen)\"", file: file, line: line)
        }
        try assert(states.map { picture(of: $0, named: $0.rawValue) }, file: file, line: line)
    }

    /// Draws `state` as `assertStates` does, compared with the reference `name` names: the state as a device lab
    /// switch draws it, which is not a designed state of its own (`LabSwapListPictureTests`).
    static func assertState(
        _ state: DesignedState, named name: String, file: StaticString = #filePath, line: UInt = #line
    ) throws {
        try assert([picture(of: state, named: name)], file: file, line: line)
    }

    /// The state's picture: its app is built when the picture is drawn, not all of them first.
    private static func picture(of state: DesignedState, named name: String) -> Picture {
        Picture(name: name, presents: state.presentsOverScreen, scrolled: state.scrolled) {
            let app = state.appModel()
            return (AnyView(RootScreen(model: app)), { state.openSystemDialog(in: app) })
        }
    }

    /// Draws each view on the screen and compares its picture with its reference, named as given: what the app
    /// draws outside a screen, from a fixture (the lock-screen card's faces). Named like a state's, so the time
    /// limit counts each.
    static func assertPictures(
        _ pictures: [(name: String, view: () -> AnyView)], file: StaticString = #filePath, line: UInt = #line
    ) throws {
        // Nothing is presented over them.
        let pictures = pictures.map { picture in
            Picture(name: picture.name, presents: false) { (picture.view(), { false }) }
        }
        try assert(pictures, file: file, line: line)
    }

    /// A picture to take: its reference's name, whether its view presents something over its screen itself (a
    /// state's sheet), and the view with what it does once its screen is shown, which says whether it asked for
    /// something presented over the screen (the system's dialog). The picture waits for either.
    struct Picture {
        let name: String
        let presents: Bool
        /// How far the screen's page is scrolled from its top before the picture is taken (`DesignedState.scrolled`).
        var scrolled = 0.0
        let make: () -> (view: AnyView, afterShown: () -> Bool)
    }

    private static func assert(_ pictures: [Picture], file: StaticString, line: UInt) throws {
        // An animation still running when the picture is taken makes it depend on timing, and one that moves no
        // frame (a fade, a rolling number) gets past `settle`.
        guard !UIView.areAnimationsEnabled else {
            XCTFail(
                "Pictures need animations off: the Apex scheme's test action passes -UITest", file: file, line: line)
            return
        }
        guard let scene = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }).first else {
            throw MissingWindowScene()
        }
        // The simulator's pasteboard outlives a run: Add link's Paste is drawn lit while it holds text (a journey
        // pastes, issue 357), so every picture is drawn with it empty, as the references were.
        UIPasteboard.general.items = []
        for picture in pictures {
            assert(picture, in: scene, file: file, line: line)
        }
    }

    /// The picture's view in a new window in the host app's scene, compared with the reference it names.
    private static func assert(_ picture: Picture, in scene: UIWindowScene, file: StaticString, line: UInt) {
        let window = UIWindow(windowScene: scene)
        defer { tearDown(window) }
        guard let shown = show(picture, in: window, file: file, line: line) else { return }
        assertSnapshot(
            of: Self.picture(of: window, file: file, line: line),
            as: strategy,
            named: picture.name,
            file: file,
            testName: "state",
            line: line
        )
        // Drawing the window runs the run loop once more, so a sheet that came too late to be caught before is
        // often up by now (the review of #280).
        if shown == .alone { failIfUnlisted(picture, presentsIn: window, file: file, line: line) }
    }

    /// Shows the picture's view in `window` and waits until it is still, with what it presents over its screen in
    /// place: a listed state's sheet (`DesignedState.presentsOverScreen`) is waited for from the start, a system
    /// dialog once asked for. Nil, after a failure, when no picture of it may be taken: a picture of the screen
    /// without its sheet or dialog must never be compared, nor become a reference.
    static func show(_ picture: Picture, in window: UIWindow, file: StaticString, line: UInt) -> Shown? {
        let (view, afterShown) = picture.make()
        // No field takes real focus in a picture, so none draws the caret, which blinks (`takesFocusOnAppear`).
        window.rootViewController = UIHostingController(rootView: view.environment(\.takesFocusOnAppear, false))
        window.makeKeyAndVisible()
        if !picture.presents {
            settle(window)
            if picture.scrolled > 0 {
                guard scroll(window, by: picture.scrolled) else {
                    XCTFail("\(picture.name): no page to scroll", file: file, line: line)
                    return nil
                }
                settle(window)
            }
            guard afterShown() else {
                return failIfUnlisted(picture, presentsIn: window, file: file, line: line) ? nil : .alone
            }
        }
        guard settle(window, untilPresented: true) else {
            XCTFail("\(picture.name): nothing was presented within \(stillTimeout) s", file: file, line: line)
            return nil
        }
        return .withWhatItPresents
    }

    /// How a picture's screen was shown: alone, or with the sheet or dialog it was waited for with.
    enum Shown {
        case alone
        case withWhatItPresents
    }

    /// Fails a picture whose view presents over its screen without being listed: it would have depended on how fast
    /// the Mac was. Says whether it failed.
    @discardableResult
    private static func failIfUnlisted(
        _ picture: Picture, presentsIn window: UIWindow, file: StaticString, line: UInt
    ) -> Bool {
        guard !picture.presents, window.rootViewController?.presentedViewController != nil else { return false }
        XCTFail(
            "\(picture.name) presents over its screen: add it to DesignedState.presentsOverScreen",
            file: file,
            line: line)
        return true
    }

    /// Torn down, so windows do not pile up across states. A sheet the state had open is closed first.
    static func tearDown(_ window: UIWindow) {
        window.rootViewController?.dismiss(animated: false)
        window.rootViewController = nil
        window.isHidden = true
    }
}

extension SnapshotHost {
    /// How far apart two reads of the window's frames are, and how long they may go on differing.
    private static let stillInterval: TimeInterval = 0.25
    private static let stillTimeout: TimeInterval = 5

    /// Runs the main run loop until two reads of every view's frame in a row match: layout and the first commits
    /// are done. Frames, not draws: filing-cabinet found that drawing the window to compare changed how the glass
    /// settled. With `untilPresented`, also until something is presented over the window's root; false when it
    /// never is before the timeout.
    @discardableResult
    private static func settle(_ window: UIWindow, untilPresented: Bool = false) -> Bool {
        let deadline = Date(timeIntervalSinceNow: stillTimeout)
        var last = frames(in: window, of: window)
        while Date.now < deadline {
            RunLoop.main.run(until: Date(timeIntervalSinceNow: stillInterval))
            let next = frames(in: window, of: window)
            // Presented and done arriving: a sheet still being presented has its final frame before it is in place.
            let isPresented = window.rootViewController?.presentedViewController.map { !$0.isBeingPresented } ?? false
            if next == last, isPresented || !untilPresented { return true }
            last = next
        }
        return !untilPresented
    }

    /// Scrolls the page on the screen `distance` points from its top, as a finger would leave it, and no further
    /// than its end: the tallest scroll view shown that scrolls vertically, so a row of chips or a week strip is never
    /// taken for it. False when there is none.
    private static func scroll(_ window: UIWindow, by distance: Double) -> Bool {
        // The page shown: a pushed screen's, not the tab's page under it, which is as tall and comes first.
        let page = scrollViews(in: window)
            .filter { !$0.isHidden && $0.window != nil && $0.contentSize.height > $0.bounds.height }
            .filter { isShown($0, in: window) }
            .max { $0.bounds.height < $1.bounds.height }
        guard let page else { return false }
        let end = page.contentSize.height - page.bounds.height + page.adjustedContentInset.bottom
        // Told as a drag, begun and ended: a pushed page holds itself at rest until it has been moved
        // (`PushedPage`), and an offset set with no drag is not a move.
        page.delegate?.scrollViewWillBeginDragging?(page)
        page.setContentOffset(
            CGPoint(x: page.contentOffset.x, y: min(distance - page.adjustedContentInset.top, end)), animated: false)
        page.delegate?.scrollViewDidEndDragging?(page, willDecelerate: false)
        return true
    }

    /// Whether a touch at the middle of `page` lands in it: nothing above covers it.
    private static func isShown(_ page: UIScrollView, in window: UIWindow) -> Bool {
        let frame = page.convert(page.bounds, to: window)
        return window.hitTest(CGPoint(x: frame.midX, y: frame.midY), with: nil)?.isDescendant(of: page) == true
    }

    private static func scrollViews(in view: UIView) -> [UIScrollView] {
        ((view as? UIScrollView).map { [$0] } ?? []) + view.subviews.flatMap(scrollViews)
    }

    private static func frames(in window: UIWindow, of view: UIView) -> [CGRect] {
        [view.convert(view.bounds, to: window)] + view.subviews.flatMap { frames(in: window, of: $0) }
    }
}

/// The app-hosted test found no window scene in its host app.
struct MissingWindowScene: Error {}
