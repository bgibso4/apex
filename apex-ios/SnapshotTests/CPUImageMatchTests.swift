import SnapshotTesting
import UIKit
import XCTest

@MainActor
final class CPUImageMatchTests: XCTestCase {
    /// The pictures' own limit: delta E 2.5 (Ben, 2026-12-03, issue 256). It was 2.0 until Apple's glass, drawing
    /// the tab bar and the ••• button one of two stable ways, put one pixel of `live.rpe` at 2.04.
    private static let precision = SnapshotHost.perceptualPrecision

    func testIdenticalImagesMatch() {
        let image = Self.image(fill: 128)
        XCTAssertTrue(CPUImageMatch.matches(image, image, perceptualPrecision: Self.precision))
    }

    func testOneLevelOffOnOnePixelMatches() {
        let old = Self.image(fill: 128)
        let new = Self.image(fill: 128, oddPixel: 129)
        XCTAssertTrue(CPUImageMatch.matches(old, new, perceptualPrecision: Self.precision))
    }

    func testAVisibleChangeOnOnePixelFails() {
        // Grey 128 to 138 is a CIE76 delta E of about 3.9: over the threshold of 2.5.
        let old = Self.image(fill: 128)
        let new = Self.image(fill: 128, oddPixel: 138)
        XCTAssertFalse(CPUImageMatch.matches(old, new, perceptualPrecision: Self.precision))
    }

    /// Issue 256: the glass's other way of drawing put one pixel at delta E 2.04. Grey 128 to 134 is 2.34: over the
    /// old limit of 2.0, within 2.5.
    func testAPixelBetweenTheOldLimitAndTheNewMatches() {
        let old = Self.image(fill: 128)
        let new = Self.image(fill: 128, oddPixel: 134)
        XCTAssertTrue(CPUImageMatch.matches(old, new, perceptualPrecision: Self.precision))
        XCTAssertFalse(CPUImageMatch.matches(old, new, perceptualPrecision: 0.98))
    }

    func testDifferentSizesFail() {
        let old = Self.image(fill: 128, side: 4)
        let new = Self.image(fill: 128, side: 5)
        XCTAssertFalse(CPUImageMatch.matches(old, new, perceptualPrecision: Self.precision))
    }

    func testExactPrecisionRejectsAnyDifference() {
        let old = Self.image(fill: 128)
        let new = Self.image(fill: 128, oddPixel: 129)
        XCTAssertFalse(CPUImageMatch.matches(old, new, perceptualPrecision: 1))
    }

    /// The strategy checks `CPUImageMatch` first; what that rejects must still reach the library and fail.
    func testTheStrategyStillReportsAVisibleChange() {
        let diff = SnapshotHost.strategy.diffing.diffV2
        XCTAssertNotNil(diff(Self.image(fill: 255), Self.image(fill: 255, oddPixel: 0)))
    }

    /// The byte check that settles most pictures: identical buffers are the same, and any one byte off or a
    /// different length is not, so the picture goes on to the per-pixel comparison as before.
    func testOnlyIdenticalBuffersAreTheSameBytes() {
        let buffer: [UInt8] = [1, 2, 3, 4, 5, 6, 7, 8]
        XCTAssertTrue(CPUImageMatch.sameBytes(buffer, buffer))
        XCTAssertTrue(CPUImageMatch.sameBytes([], []))
        for index in buffer.indices {
            var changed = buffer
            changed[index] &+= 1
            XCTAssertFalse(CPUImageMatch.sameBytes(buffer, changed), "byte \(index)")
        }
        XCTAssertFalse(CPUImageMatch.sameBytes(buffer, Array(buffer.dropLast())))
    }

    /// A square grey image at scale 1 in standard range, with an optional differing pixel at (1, 1).
    private static func image(fill: CGFloat, oddPixel: CGFloat? = nil, side: Int = 4) -> UIImage {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.preferredRange = .standard
        let size = CGSize(width: side, height: side)
        return UIGraphicsImageRenderer(size: size, format: format).image { context in
            UIColor(white: fill / 255, alpha: 1).setFill()
            context.fill(CGRect(origin: .zero, size: size))
            if let oddPixel {
                UIColor(white: oddPixel / 255, alpha: 1).setFill()
                context.fill(CGRect(x: 1, y: 1, width: 1, height: 1))
            }
        }
    }
}
