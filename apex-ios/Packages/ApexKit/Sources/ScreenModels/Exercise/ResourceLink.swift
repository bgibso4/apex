import Foundation

/// What Resources makes of an address with nothing fetched (exercise-detail-notes, "Resources": "No title: built
/// from the link (Instagram reel, TikTok video, YouTube video, otherwise the site's address), with the start of the
/// address under it"): a link whose preview found no title, or one never fetched (kept before previews).
public nonisolated enum ResourceLink {
    /// The address as it is kept: what was typed or pasted, trimmed, with `https://` in front when it has no scheme.
    /// Nil for one that is no web address (no host with a dot in it): ✓ stays grey.
    public static func address(_ typed: String) -> String? {
        let trimmed = typed.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !trimmed.contains(" ") else { return nil }
        let address = trimmed.contains("://") ? trimmed : "https://" + trimmed
        guard
            let url = URL(string: address), let scheme = url.scheme?.lowercased(), ["http", "https"].contains(scheme),
            let host = url.host(), host.contains("."), !host.hasPrefix("."), !host.hasSuffix(".")
        else { return nil }
        return address
    }

    /// The row's title for an address: the kind of video for a site the app knows, else the site's address.
    public static func title(of address: String) -> String {
        videoSite(of: address)?.video ?? site(of: address)
    }

    /// The line under a title of the page's own, or his (the demo's `src`): the video site's name, else the site's
    /// address.
    static func siteName(of address: String) -> String {
        videoSite(of: address)?.rawValue ?? site(of: address)
    }

    /// Whether the address is a video's, whose picture takes the play mark (YouTube, TikTok, an Instagram reel).
    static func isVideo(_ address: String) -> Bool { videoSite(of: address) != nil }

    /// The sites whose links are videos: each its name, and what its video is called.
    private enum VideoSite: String {
        case instagram = "Instagram"
        case tiktok = "TikTok"
        case youtube = "YouTube"

        var video: String {
            switch self {
            case .instagram: "Instagram reel"
            case .tiktok: "TikTok video"
            case .youtube: "YouTube video"
            }
        }
    }

    private static func videoSite(of address: String) -> VideoSite? {
        let site = self.site(of: address)
        if site == "instagram.com" || site.hasSuffix(".instagram.com") { return .instagram }
        if site == "tiktok.com" || site.hasSuffix(".tiktok.com") { return .tiktok }
        if ["youtube.com", "youtu.be", "m.youtube.com"].contains(site) { return .youtube }
        return nil
    }

    /// The line under the title: the start of the address, without its scheme or `www.` (the row cuts it).
    public static func source(of address: String) -> String {
        address.replacing(/^[a-zA-Z]+:\/\//, with: "").replacing(/^www\./, with: "")
    }

    /// The site's address: its host without `www.`.
    private static func site(of address: String) -> String {
        let host = URL(string: address)?.host()?.lowercased() ?? address
        return host.hasPrefix("www.") ? String(host.dropFirst(4)) : host
    }
}
