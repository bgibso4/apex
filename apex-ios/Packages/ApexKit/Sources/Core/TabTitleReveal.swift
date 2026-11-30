/// How much of a tab's small title shows in the bar. A tab opens on its large title, which scrolls away with the
/// content; once it has gone under the bar the small one shows, centred on the buttons' row.
/// Design: APEX README, "Large titles" (owner 2026-11-24, amended by Home turn 37c). The distances are the Home
/// demo's own arithmetic (`stdOp` in design/export/app/home.dc.html).
public struct TabTitleReveal: Equatable, Sendable {
    /// The small title starts to show when this much of the large one is still below the bar.
    private static let early = 8.0
    /// And is whole once the page has scrolled this much further.
    private static let fade = 16.0

    /// The small title's opacity, from 0 to 1.
    public let small: Double

    /// - Parameters:
    ///   - scrolled: how far the page is scrolled from its top; negative when it is pulled down.
    ///   - titleHeight: the height of the large title's row. Nothing shows until it has been measured.
    public init(scrolled: Double, titleHeight: Double) {
        guard titleHeight > 0 else {
            small = 0
            return
        }
        small = min(max((scrolled - titleHeight + Self.early) / Self.fade, 0), 1)
    }
}
