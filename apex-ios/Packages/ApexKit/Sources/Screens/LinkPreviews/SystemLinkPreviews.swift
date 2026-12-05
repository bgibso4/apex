import Core
import LinkPresentation
import UIKit

/// The link previews' one conformer (Ben's pick A, 2026-12-04, a trial: "We will evaluate what it looks like with
/// apples"): Apple's LinkPresentation, which asks the page itself, as Messages does with a pasted link. The only file
/// importing it (`scripts/gateways.txt`); the app sets it on `ProgramsModel.linkPreviews`, and option B, his
/// Cloudflare Worker, would be another conformer in its place. Only the page's own picture is kept, cut to the row's
/// tile: a site's icon (Instagram often gives only that) leaves the link tile.
public final class SystemLinkPreviews: LinkPreviews {
    private nonisolated enum Metric {
        /// The row's tile, at the phone's 3×.
        static let tile = LinkTile.size
        static let scale: CGFloat = 3
        static let quality: CGFloat = 0.8
        /// A fetch that has not answered in this time fails: the row stays today's.
        static let timeout: TimeInterval = 10
        static let imageType = "public.image"
    }

    public init() {}

    public func preview(of address: URL) async throws -> LinkPreview {
        // One provider a fetch: Apple's rule for LPMetadataProvider.
        let provider = LPMetadataProvider()
        provider.timeout = Metric.timeout
        let metadata = try await provider.startFetchingMetadata(for: address)
        return LinkPreview(title: metadata.title, image: await picture(metadata.imageProvider))
    }

    /// The page's picture as a JPEG of the tile; nil when it has none or it cannot be read.
    private func picture(_ provider: NSItemProvider?) async -> Data? {
        guard let provider else { return nil }
        let data: Data? = await withCheckedContinuation { continuation in
            provider.loadDataRepresentation(forTypeIdentifier: Metric.imageType) { data, _ in
                continuation.resume(returning: data)
            }
        }
        guard let data else { return nil }
        return await Self.tile(of: data, over: UIColor(Tokens.Color.linkPictureBackdrop).cgColor)
    }

    /// `data`'s image cut to the tile (`LinkPictureTile`) over `backdrop` (the token `link-picture-backdrop`), as a
    /// JPEG. Off the main actor: a page's picture can be large, and decoding and drawing it there would stall the
    /// sheet's spinner.
    @concurrent private static func tile(of data: Data, over backdrop: CGColor) async -> Data? {
        guard let image = UIImage(data: data), let upright = upright(image),
            let cut = LinkPictureTile.cut(
                upright, size: Metric.tile, scale: Metric.scale, backdrop: backdrop)
        else { return nil }
        return UIImage(cgImage: cut).jpegData(compressionQuality: Metric.quality)
    }

    /// The image's pixels the right way up: a photo turned by its EXIF orientation is drawn upright first.
    private nonisolated static func upright(_ image: UIImage) -> CGImage? {
        guard image.imageOrientation != .up else { return image.cgImage }
        let format = UIGraphicsImageRendererFormat()
        format.scale = image.scale
        format.opaque = false
        return UIGraphicsImageRenderer(size: image.size, format: format).image { _ in image.draw(at: .zero) }.cgImage
    }
}
