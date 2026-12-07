import Core
import LinkPresentation
import OSLog
import UIKit

/// The link previews' one conformer (Ben's pick A, 2026-12-04, a trial: "We will evaluate what it looks like with
/// apples"): Apple's LinkPresentation, which asks the page itself, as Messages does with a pasted link. The only file
/// importing it (`scripts/gateways.txt`); the app sets it on `ProgramsModel.linkPreviews`, and option B, his
/// Cloudflare Worker, would be another conformer in its place. Only the page's own picture is kept, cut to the row's
/// tile: a site's icon (Instagram often gives only that) leaves the link tile.
///
/// The title is the page's own (Ben's pick, 2026-12-07, issue 383: LinkPresentation gave a YouTube video its
/// channel's name): this type also fetches the page's HTML with `URLSession`, the app's only reach to a web page, at
/// the same time as LinkPresentation, and reads it with `PageTitle`. Apple's title is kept only when the page gives
/// none.
public final class SystemLinkPreviews: LinkPreviews {
    private nonisolated enum Metric {
        /// The row's tile, at the phone's 3×.
        static let tile = LinkTile.size
        static let scale: CGFloat = 3
        static let quality: CGFloat = 0.8
        /// A fetch that has not answered in this time fails: the row stays today's.
        static let timeout: TimeInterval = 10
        static let imageType = "public.image"
        /// The most of a page read for its title: YouTube's head ends near 880 KB (curl, 2026-12-07).
        static let pageLimit = 2_000_000
        /// The page is asked for as the Mac's Safari asks: YouTube gives a phone's Safari, and this app's own
        /// agent, a page whose head says only "YouTube" (curl, 2026-12-07); the Mac's gets its `og:title`.
        static let userAgent =
            "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/27.0 Safari/605.1.15"
    }

    /// The page fetch's own session: nothing kept between fetches (no cookies, no cache on disk).
    private let session: URLSession

    public init() {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.timeoutIntervalForRequest = Metric.timeout
        configuration.timeoutIntervalForResource = Metric.timeout
        configuration.httpAdditionalHeaders = ["User-Agent": Metric.userAgent]
        session = URLSession(configuration: configuration)
    }

    /// The page's title and Apple's preview, fetched together: either may fail alone. Throws Apple's error when
    /// neither gave anything.
    public func preview(of address: URL) async throws -> LinkPreview {
        async let pageTitle = Self.pageTitle(of: address, in: session)
        let system: Result<LinkPreview, any Error>
        do { system = .success(try await systemPreview(of: address)) } catch { system = .failure(error) }
        // try?: Apple's failure is not the end while the page gave its title; it is thrown below when it is.
        if let preview = LinkPreview(pageTitle: await pageTitle, system: try? system.get()) { return preview }
        return try system.get()  // Reached only when Apple's fetch failed too, so this throws its error.
    }

    /// Apple's preview: its title and the page's picture.
    private func systemPreview(of address: URL) async throws -> LinkPreview {
        // One provider a fetch: Apple's rule for LPMetadataProvider.
        let provider = LPMetadataProvider()
        provider.timeout = Metric.timeout
        let metadata = try await provider.startFetchingMetadata(for: address)
        return LinkPreview(title: metadata.title, image: await picture(metadata.imageProvider))
    }

    /// The title the page at `address` gives itself; nil when it cannot be fetched, is not a web page, or has none.
    /// Only a web page's first bytes are read (`pageLimit`): anything else (a video, a PDF) is let go at its headers.
    /// Off the main actor: a page can be a megabyte (YouTube's), and reading it there would stall the sheet.
    @concurrent private static func pageTitle(of address: URL, in session: URLSession) async -> String? {
        do {
            let (bytes, response) = try await session.bytes(from: address)
            guard let response = response as? HTTPURLResponse, (200..<300).contains(response.statusCode),
                response.mimeType?.lowercased().contains("html") == true
            else { return nil }
            var page = Data()
            for try await byte in bytes {
                page.append(byte)
                if page.count == Metric.pageLimit { break }
            }
            return PageTitle.read(fromPage: page)
        } catch {
            logger.debug("No page title: \(String(describing: error), privacy: .public)")
            return nil
        }
    }

    private nonisolated static let logger = Logger(subsystem: "com.cadre.apex", category: "Screens")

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
