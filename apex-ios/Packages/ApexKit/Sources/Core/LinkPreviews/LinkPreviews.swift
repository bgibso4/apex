import Foundation

/// The gateway to whatever fetches a link's preview (Ben, 2026-12-04, pick 2: A, Apple's own link previews, as a
/// trial: "We will evaluate what it looks like with apples"). The app uses only this; the one conformer that reaches
/// outside (`SystemLinkPreviews`, the only place importing LinkPresentation, and the only one fetching a web page with
/// `URLSession`, for the page's own title: issue 383) is set by the app, so another source
/// (his Cloudflare Worker, option B) can replace it without the rest changing. Tests, designed states and the UI tests'
/// app plug in a stand-in that never reaches the network.
@MainActor
public protocol LinkPreviews {
    /// The preview of the page at `address`. Throws when the page cannot be reached or says nothing.
    func preview(of address: URL) async throws -> LinkPreview
}

/// No previews: every fetch fails at once. What a model has until the app gives it the real gateway, and what the UI
/// tests' app runs with.
public struct NoLinkPreviews: LinkPreviews {
    public init() {}

    public func preview(of address: URL) async throws -> LinkPreview { throw NoPreview() }

    struct NoPreview: Error {}
}
