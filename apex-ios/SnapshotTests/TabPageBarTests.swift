import Screens
import SwiftUI
import TestSupport
import UIKit
import XCTest

/// A tab's small title shows in the bar once its page has scrolled, on the screen's centre. Put in the bar as its
/// centre item, framed to the room the buttons leave, iOS sometimes never showed it until the page was built again
/// (issue 361: Progress's, 9 of 720 pictures), so the page draws it itself; and a long line under it once moved it
/// off the centre (issue 134). Each tab is drawn scrolled, as a picture is, and its bar read.
@MainActor
final class TabPageBarTests: XCTestCase {
    /// What the bar's buttons keep on each side: `TabPage.barSide`.
    private static let barSide: CGFloat = 76
    /// The small title's row, on the bar's row of buttons, clear of the line above and under it: iOS 27's bar is 54
    /// pt, its row of buttons the top 44 (`TabPage.buttonRow`).
    private static let titleRow: ClosedRange<CGFloat> = 12...32
    /// Scrolled past the large title and its line: both copies in the bar are whole.
    private static let scrolled = 200.0
    /// Brighter than the bar's band and what it covers: any of the title's colours.
    private static let lit: UInt8 = 90

    func testHomesSmallTitleShows() throws {
        try assertSmallTitleOnTheCentre(of: .homeWorkoutDay)
    }

    func testTheWorkoutTabsSmallTitleShows() throws {
        try assertSmallTitleOnTheCentre(of: .workoutToday)
    }

    func testProgresssSmallTitleShows() throws {
        try assertSmallTitleOnTheCentre(of: .progressSixMonths)
    }

    func testTheRunTabsSmallTitleShows() throws {
        try assertSmallTitleOnTheCentre(of: .runTab)
    }

    func testASmallTitleOverALongLineStaysOnTheCentre() throws {
        try assertSmallTitleOnTheCentre(of: .homeScrolledLongName)
    }

    /// Draws the state's screen scrolled, as its picture is drawn, and finds the lit pixels on the small title's row
    /// between the bar's buttons: there must be some, centred on the screen to a point.
    private func assertSmallTitleOnTheCentre(of state: DesignedState) throws {
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        defer { SnapshotHost.tearDown(window) }
        let picture = SnapshotHost.Picture(name: state.rawValue, presents: false, scrolled: Self.scrolled) {
            (AnyView(RootScreen(model: state.appModel())), { false })
        }
        XCTAssertNotNil(SnapshotHost.show(picture, in: window, file: #filePath, line: #line))
        let bar = try XCTUnwrap(Self.views(in: window).first { $0 is UINavigationBar }, "a navigation bar")
        let barTop = bar.convert(bar.bounds, to: window).minY
        let image = SnapshotHost.picture(of: window, file: #filePath, line: #line)
        let row = CGRect(
            x: Self.barSide,
            y: barTop + Self.titleRow.lowerBound,
            width: window.bounds.width - 2 * Self.barSide,
            height: Self.titleRow.upperBound - Self.titleRow.lowerBound)
        let lit = try XCTUnwrap(Self.litColumns(of: image, in: row), "\(state.rawValue): no small title in the bar")
        XCTAssertEqual((lit.lowerBound + lit.upperBound) / 2, window.bounds.midX, accuracy: 1, "\(state.rawValue)")
    }

    /// The points from the first to the last column of `rect` with a lit pixel in it; nil when none is lit.
    private static func litColumns(of image: UIImage, in rect: CGRect) throws -> ClosedRange<CGFloat>? {
        let cgImage = try XCTUnwrap(image.cgImage)
        let scale = image.scale
        let width = cgImage.width
        let height = cgImage.height
        var pixels = [UInt8](repeating: 0, count: width * height * 4)
        let context = try XCTUnwrap(
            CGContext(
                data: &pixels,
                width: width,
                height: height,
                bitsPerComponent: 8,
                bytesPerRow: width * 4,
                space: CGColorSpaceCreateDeviceRGB(),
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        context.draw(cgImage, in: CGRect(x: 0, y: 0, width: width, height: height))
        var columns: [Int] = []
        for column in Int(rect.minX * scale)..<Int(rect.maxX * scale) {
            let isLit = (Int(rect.minY * scale)..<Int(rect.maxY * scale)).contains { row in
                let pixel = (row * width + column) * 4
                return pixels[pixel..<pixel + 3].contains { $0 > lit }
            }
            if isLit { columns.append(column) }
        }
        guard let first = columns.first, let last = columns.last else { return nil }
        return CGFloat(first) / scale...CGFloat(last + 1) / scale
    }

    private static func views(in view: UIView) -> [UIView] {
        [view] + view.subviews.flatMap(views)
    }
}
