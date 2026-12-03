import Foundation

/// What Resources makes of an address with nothing fetched (exercise-detail-notes, "Resources": "No title: built
/// from the link (Instagram reel, TikTok video, YouTube video, otherwise the site's address), with the start of the
/// address under it"). Nothing is fetched yet (NEEDS BEN: the preview's fetch), so every row is this.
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
        let site = self.site(of: address)
        if site == "instagram.com" || site.hasSuffix(".instagram.com") { return "Instagram reel" }
        if site == "tiktok.com" || site.hasSuffix(".tiktok.com") { return "TikTok video" }
        if ["youtube.com", "youtu.be", "m.youtube.com"].contains(site) { return "YouTube video" }
        return site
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
