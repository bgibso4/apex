import Foundation

/// A page's own title, read from its HTML (Ben's pick, 2026-12-07, issue 383: "The app reads the page's own title
/// itself. For every link"): its `og:title`, else its `<title>`, with HTML entities decoded and white space run onto
/// one line. Apple's LinkPresentation gave a YouTube video its channel's name. Only the page's head is read: a
/// `<title>` inside the body (an SVG's) is not the page's. No HTML parser: the two tags are all it needs.
public enum PageTitle {
    /// The title `html` gives itself; nil when it has none, or only white space.
    public static func read(from html: String) -> String? {
        let head = head(of: html)
        return ogTitle(in: head) ?? titleElement(in: head)
    }

    /// The page up to where its body begins, or all of it when it never says.
    private static func head(of html: String) -> Substring {
        let end = html.firstRange(of: /<\/head\s*>|<body\b/.ignoresCase())?.lowerBound ?? html.endIndex
        return html[..<end]
    }

    /// The content of the first `<meta property="og:title">` (or `name="og:title"`) that says something.
    private static func ogTitle(in head: Substring) -> String? {
        for tag in head.matches(of: /<meta\b[^>]*>/.ignoresCase()) {
            let attributes = attributes(of: tag.output)
            let key = (attributes["property"] ?? attributes["name"])?.lowercased()
            if key == "og:title", let content = attributes["content"], let title = cleaned(content) {
                return title
            }
        }
        return nil
    }

    private static func titleElement(in head: Substring) -> String? {
        guard let element = head.firstMatch(of: /<title\b[^>]*>(.*?)<\/title\s*>/.ignoresCase().dotMatchesNewlines())
        else { return nil }
        return cleaned(element.output.1)
    }

    /// A tag's attributes by lowercased name, their values as written (quoted either way, or bare).
    private static func attributes(of tag: Substring) -> [String: Substring] {
        var attributes: [String: Substring] = [:]
        for match in tag.matches(of: /([A-Za-z_:][-A-Za-z0-9_:.]*)\s*=\s*(?:"([^"]*)"|'([^']*)'|([^\s"'>]+))/) {
            let (_, name, double, single, bare) = match.output
            attributes[name.lowercased()] = double ?? single ?? bare
        }
        return attributes
    }

    /// `raw` decoded, its white space runs made one space and trimmed; nil when nothing is left.
    private static func cleaned(_ raw: Substring) -> String? {
        let words = decoded(raw).split(whereSeparator: \.isWhitespace)
        return words.isEmpty ? nil : words.joined(separator: " ")
    }

    /// `raw` with its character references replaced: numeric ones, and the named ones titles use. Anything else
    /// (an unknown name, a bare `&`) stays as written.
    private static func decoded(_ raw: Substring) -> String {
        String(
            raw.replacing(/&(?:#([0-9]{1,7})|#[xX]([0-9A-Fa-f]{1,6})|([A-Za-z]+));/) { match in
                let (written, decimal, hex, name) = match.output
                return scalar(decimal: decimal, hex: hex, name: name).map { String(Character($0)) } ?? String(written)
            })
    }

    /// The character a reference names: by its decimal or hexadecimal number, or by its name.
    private static func scalar(decimal: Substring?, hex: Substring?, name: Substring?) -> Unicode.Scalar? {
        if let decimal { return UInt32(decimal).flatMap(Unicode.Scalar.init) }
        if let hex { return UInt32(hex, radix: 16).flatMap(Unicode.Scalar.init) }
        return name.flatMap { named[String($0)] }
    }

    private static let named: [String: Unicode.Scalar] = [
        "amp": "&", "lt": "<", "gt": ">", "quot": "\"", "apos": "'", "nbsp": "\u{A0}",
        "ndash": "\u{2013}", "mdash": "\u{2014}", "hellip": "\u{2026}", "middot": "\u{B7}", "bull": "\u{2022}",
        "lsquo": "\u{2018}", "rsquo": "\u{2019}", "ldquo": "\u{201C}", "rdquo": "\u{201D}",
        "copy": "\u{A9}", "reg": "\u{AE}", "trade": "\u{2122}",
    ]
}
