/// Whether a page's bar shows its soft edge: only once content has scrolled under the bar, never while the page
/// is at rest (APEX README, "Large titles": "While the page sits where it opened the bar has no soft edge; it comes
/// in once content scrolls under the bar"). Left to the system the edge is drawn whenever the page is scrolled from
/// its very top, and both pages rest otherwise: a pushed page scrolled by its large title, a tab's page starting
/// into the bar.
public enum BarEdge {
    /// A page this near its rest is at rest: a scroll view reports where it is to a fraction of a pixel.
    public static let restTolerance = 0.5

    /// - Parameters:
    ///   - scrolled: how far the page is scrolled from its very top.
    ///   - rest: how far it is scrolled where it rests.
    public static func shows(scrolled: Double, rest: Double) -> Bool {
        scrolled - rest > restTolerance
    }
}
