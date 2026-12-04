import Core
import Testing

/// The bar's small wordmark is centred at a fractional x, and its raster mark, resampled there, was drawn on
/// different pixels from one run to the next (issue 134). A width centred in another starts on a whole pixel when
/// both are whole pixels, both odd or both even.
struct PixelGridTests {
    /// The bar's item on an iPhone 17 is 250 pt, 750 pixels: even.
    /// Widths in pixels at 3x: what is laid out, and what it is framed to.
    private static let inEven: [(Double, Double)] = [(30, 30), (30.3, 32), (31.2, 32), (32, 32), (33, 34)]
    private static let inOdd: [(Double, Double)] = [(30, 31), (31, 31), (31.2, 33)]

    @Test(arguments: inEven)
    func inAnEvenContainerAWidthBecomesAnEvenNumberOfPixels(width: Double, framed: Double) {
        #expect(abs(PixelGrid.width(width / 3, centredIn: 250, scale: 3) * 3 - framed) < 1e-6)
    }

    /// On a 393 pt phone the item is 241 pt, 723 pixels: odd.
    @Test(arguments: inOdd)
    func inAnOddContainerAWidthBecomesAnOddNumberOfPixels(width: Double, framed: Double) {
        #expect(abs(PixelGrid.width(width / 3, centredIn: 241, scale: 3) * 3 - framed) < 1e-6)
    }

    @Test func centredItStartsOnAWholePixel() {
        for container in [241.0, 250] {
            for hundredth in 0..<2000 {
                let width = PixelGrid.width(Double(hundredth) / 100, centredIn: container, scale: 3)
                let start = (container - width) / 2 * 3
                #expect(abs(start - start.rounded()) < 1e-6)
                #expect(width >= Double(hundredth) / 100 - 1e-9)
            }
        }
    }
}
