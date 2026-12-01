/// How much of a pushed screen's two titles shows. The page rests with its large title just out of sight, on the
/// small one in the bar; pulling down brings the large one in as the small one fades out.
/// Design: APEX README, "Pushed screens" (Header Audit Demo, H1). The distances are the demos' own arithmetic, the
/// script at the foot of design/export/app/preview.dc.html (`_h1`).
public struct TitleReveal: Equatable, Sendable {
    /// The large title is whole once the page is pulled this far down from rest.
    private static let largeIn = 36.0
    /// The small title is gone once the page is pulled this far, having faded over `smallFade` on the way.
    private static let smallOut = 18.0
    private static let smallFade = 16.0
    /// A page this near its rest is at rest: a scroll view reports where it is to a fraction of a pixel.
    public static let restTolerance = 0.5

    /// The large title's opacity, from 0 to 1.
    public let large: Double
    /// The small title's opacity, from 0 to 1.
    public let small: Double
    /// Whether the bar's soft edge shows: only once content has scrolled under the bar, never at rest (APEX README,
    /// "Large titles": "While the page sits where it opened the bar has no soft edge; it comes in once content
    /// scrolls under the bar"). The page rests scrolled by its large title's height, so to the system its content
    /// is under the bar from the start.
    public let showsEdge: Bool

    /// - Parameters:
    ///   - scrolled: how far the page is scrolled from its very top.
    ///   - rest: how far it is scrolled where it rests, the large title just out of sight.
    public init(scrolled: Double, rest: Double) {
        let pulled = rest - scrolled
        large = Self.held(pulled / Self.largeIn)
        small = Self.held((Self.smallOut - pulled) / Self.smallFade)
        showsEdge = -pulled > Self.restTolerance
    }

    /// A share held between none and all.
    private static func held(_ share: Double) -> Double {
        min(max(share, 0), 1)
    }
}
