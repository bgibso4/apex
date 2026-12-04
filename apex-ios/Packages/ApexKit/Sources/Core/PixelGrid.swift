/// The screen's pixel grid. A raster image drawn at a fractional position is resampled, and in the bar the system
/// resampled the small wordmark's mark onto different pixels from one run to the next (issue 134). A width centred
/// in another starts on a whole pixel when the two are whole numbers of pixels, both odd or both even.
package enum PixelGrid {
    /// `width` rounded up to whole pixels at `scale` pixels a point, one more where needed to be odd or even as
    /// `container` is, so a view that wide centred in the container starts on a whole pixel.
    package static func width(_ width: Double, centredIn container: Double, scale: Double) -> Double {
        var pixels = (width * scale - tolerance).rounded(.up)
        if Int(pixels) % 2 != Int((container * scale).rounded()) % 2 { pixels += 1 }
        return pixels / scale
    }

    /// Layout reports widths a hair off a whole pixel.
    private static let tolerance = 1e-6
}
