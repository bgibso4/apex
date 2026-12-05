import Core
import CoreGraphics
import Testing

/// A link preview's picture cut to its row's tile. A real fetch (2026-12-05) found Wikipedia's picture for "Squat
/// (exercise)", a line drawing on a transparent background, kept as a solid black tile: the JPEG has no
/// transparency, and nothing was drawn behind the picture. It is drawn on the backdrop now.
struct LinkPictureTileTests {
    private static let white = CGColor(srgbRed: 1, green: 1, blue: 1, alpha: 1)
    private static let tile = CGSize(width: 84, height: 52)

    /// A transparent picture with an opaque red square in its middle shows the backdrop around the square.
    @Test func aTransparentPictureIsDrawnOnTheBackdropNotBlack() throws {
        let picture = try #require(
            Self.image(width: 120, height: 120) { context in
                context.clear(CGRect(x: 0, y: 0, width: 120, height: 120))
                context.setFillColor(CGColor(srgbRed: 1, green: 0, blue: 0, alpha: 1))
                context.fill(CGRect(x: 40, y: 40, width: 40, height: 40))
            })

        let cut = try #require(LinkPictureTile.cut(picture, size: Self.tile, scale: 3, backdrop: Self.white))

        #expect(cut.width == 252 && cut.height == 156)
        let pixels = try #require(Self.pixels(of: cut))
        #expect(pixels.at(column: 4, row: 4) == [255, 255, 255])
        #expect(pixels.at(column: 126, row: 78) == [255, 0, 0])
    }

    /// An opaque picture wider than the tile fills it, cropped at its sides: no backdrop shows.
    @Test func aWidePictureFillsTheTile() throws {
        let picture = try #require(
            Self.image(width: 400, height: 100) { context in
                context.setFillColor(CGColor(srgbRed: 0, green: 0, blue: 1, alpha: 1))
                context.fill(CGRect(x: 0, y: 0, width: 400, height: 100))
            })

        let cut = try #require(LinkPictureTile.cut(picture, size: Self.tile, scale: 3, backdrop: Self.white))

        let pixels = try #require(Self.pixels(of: cut))
        for (column, row) in [(0, 0), (251, 0), (0, 155), (251, 155), (126, 78)] {
            #expect(pixels.at(column: column, row: row) == [0, 0, 255])
        }
    }

    /// An RGBA picture drawn by `draw`, transparent where it draws nothing.
    private static func image(width: Int, height: Int, draw: (CGContext) -> Void) -> CGImage? {
        guard let space = CGColorSpace(name: CGColorSpace.sRGB),
            let context = CGContext(
                data: nil,
                width: width,
                height: height,
                bitsPerComponent: 8,
                bytesPerRow: 0,
                space: space,
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
            )
        else { return nil }
        draw(context)
        return context.makeImage()
    }

    /// The image's pixels as RGB, read back through a context of a known layout.
    private static func pixels(of image: CGImage) -> Pixels? {
        guard let space = CGColorSpace(name: CGColorSpace.sRGB),
            let context = CGContext(
                data: nil,
                width: image.width,
                height: image.height,
                bitsPerComponent: 8,
                bytesPerRow: image.width * 4,
                space: space,
                bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
            )
        else { return nil }
        context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
        guard let data = context.data else { return nil }
        let count = image.width * image.height * 4
        let bytes = Array(UnsafeBufferPointer(start: data.assumingMemoryBound(to: UInt8.self), count: count))
        return Pixels(bytes: bytes, width: image.width)
    }

    private struct Pixels {
        let bytes: [UInt8]
        let width: Int

        /// RGB at `column`, `row` counted from the top.
        func at(column: Int, row: Int) -> [UInt8] {
            let start = (row * width + column) * 4
            return Array(bytes[start..<start + 3])
        }
    }
}
