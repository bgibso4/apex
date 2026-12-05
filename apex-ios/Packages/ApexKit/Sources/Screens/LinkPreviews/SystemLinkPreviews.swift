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
        /// The row's tile (`LinkTile`, the demo's 84 × 52), at the phone's 3×.
        static let tile = CGSize(width: 84, height: 52)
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
        return await Self.tile(of: data)
    }

    /// `data`'s image, filled and centred in the tile, as a JPEG. Off the main actor: a page's picture can be large,
    /// and decoding and drawing it there would stall the sheet's spinner.
    @concurrent private static func tile(of data: Data) async -> Data? {
        guard let image = UIImage(data: data), image.size.width > 0, image.size.height > 0 else { return nil }
        let format = UIGraphicsImageRendererFormat()
        format.scale = Metric.scale
        format.opaque = true
        let fill = max(Metric.tile.width / image.size.width, Metric.tile.height / image.size.height)
        let drawn = CGSize(width: image.size.width * fill, height: image.size.height * fill)
        let origin = CGPoint(x: (Metric.tile.width - drawn.width) / 2, y: (Metric.tile.height - drawn.height) / 2)
        return UIGraphicsImageRenderer(size: Metric.tile, format: format).jpegData(
            withCompressionQuality: Metric.quality
        ) { _ in
            image.draw(in: CGRect(origin: origin, size: drawn))
        }
    }
}
