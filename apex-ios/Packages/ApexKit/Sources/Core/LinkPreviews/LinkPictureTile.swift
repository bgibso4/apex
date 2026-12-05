import CoreGraphics

/// A link preview's picture cut to its row's tile: filled and centred, cropped at its long sides, over a backdrop.
/// The picture is kept as a JPEG, which has no transparency, so a picture with some (a drawing, a logo) shows on the
/// backdrop and never on black (a real fetch of a Wikipedia page, 2026-12-05). The fetcher decodes and encodes the
/// picture; only the drawing is here, so the Mac tests hold it.
public enum LinkPictureTile {
    /// `image` cut to a tile of `size` points at `scale`, over `backdrop`; nil for an empty image or tile.
    public static func cut(_ image: CGImage, size: CGSize, scale: CGFloat, backdrop: CGColor) -> CGImage? {
        let width = Int((size.width * scale).rounded())
        let height = Int((size.height * scale).rounded())
        guard image.width > 0, image.height > 0, width > 0, height > 0,
            let space = CGColorSpace(name: CGColorSpace.sRGB),
            let context = CGContext(
                data: nil,
                width: width,
                height: height,
                bitsPerComponent: 8,
                bytesPerRow: 0,
                space: space,
                bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
            )
        else { return nil }
        let bounds = CGRect(x: 0, y: 0, width: width, height: height)
        context.setFillColor(backdrop)
        context.fill(bounds)
        let fill = max(bounds.width / CGFloat(image.width), bounds.height / CGFloat(image.height))
        let drawn = CGSize(width: CGFloat(image.width) * fill, height: CGFloat(image.height) * fill)
        context.interpolationQuality = .high
        context.draw(
            image,
            in: CGRect(
                origin: CGPoint(x: (bounds.width - drawn.width) / 2, y: (bounds.height - drawn.height) / 2),
                size: drawn))
        return context.makeImage()
    }
}
