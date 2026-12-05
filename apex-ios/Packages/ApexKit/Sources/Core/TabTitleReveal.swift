/// How much of a tab's small title, and of the line under it, shows in the bar. A tab opens on its large title
/// with a line under it ("Pillars · Week 3 of 11 · Hypertrophy"), which scroll away with the content; once the
/// title has gone under the bar the small one shows, centred on the buttons' row, and once the line has gone too
/// it shows under the small title (Ben, 2026-11-30: "we might want to put the subheader there as well").
/// Design: APEX README, "Large titles" (owner 2026-11-24, amended by Home turn 37c). The distances are the Home
/// demo's own arithmetic (`stdOp` in design/export/app/home.dc.html), used for the line as for the title.
public struct TabTitleReveal: Equatable, Sendable {
    /// Each starts to show when this much of what it stands for is still below the bar.
    private static let early = 8.0
    /// And is whole once the page has scrolled this much further.
    private static let fade = 16.0
    /// The bar's band is whole once the page has scrolled this far: the Home demo's `stdEdge`, `sy / 30`.
    private static let bandFade = 30.0

    /// The small title's opacity, from 0 to 1.
    public let small: Double
    /// The opacity of the line under it, from 0 to 1.
    public let line: Double
    /// The page's own large title's opacity: whole until it nears the bar, gone before the small one starts, so
    /// the two are never seen at once (Ben, 2026-12-01: "weirdly not centered").
    public let large: Double
    /// The page's own line's opacity, gone before the bar's starts, as the title's.
    public let pageLine: Double
    /// The opacity of the dark band the bar draws over the content under it (the Home demo's header edge), so the
    /// small title and its line are read over the band and never over the content's own text (Ben, 2026-12-04).
    public let band: Double

    /// - Parameters:
    ///   - scrolled: how far the page is scrolled from its top; negative when it is pulled down.
    ///   - titleHeight: the height of the large title's row. Nothing shows while it is 0.
    ///   - headerHeight: the height of that row and the line under it, as measured. Nothing shows until it has
    ///     been.
    ///   - intoBar: how far into the bar, above its foot, the page's top is at rest (`TabPage` starts 12 pt into
    ///     the bar). The distances are counted from the bar's foot, so the small title comes in as the large one
    ///     goes under the bar and never after: counted from the page's top, the large title and its line sat
    ///     blurred at the bar's left with nothing at its centre (Ben, 2026-12-01: "weirdly not centered"). A title
    ///     that starts in the bar (`TabPage`'s `.barTop`) is counted from the bar's top instead, its page under it,
    ///     so negative.
    ///   - titleInBar: the large title starts in the bar, under the band: the band then comes in with the small
    ///     title, not over the first 30 pt, so it never dims the large one before the small one shows (Workout
    ///     complete's live demo draws its bar's gradient as the small title's own layer, `sumBarOp`).
    public init(
        scrolled: Double, titleHeight: Double, headerHeight: Double, intoBar: Double = 0, titleInBar: Bool = false
    ) {
        guard titleHeight > 0, headerHeight > 0 else {
            band = 0
            small = 0
            line = 0
            large = 1
            pageLine = 1
            return
        }
        small = Self.shown(scrolled: scrolled, past: titleHeight - intoBar)
        band = titleInBar ? small : min(max(scrolled / Self.bandFade, 0), 1)
        line = Self.shown(scrolled: scrolled, past: headerHeight - intoBar)
        large = Self.pages(scrolled: scrolled, past: titleHeight - intoBar)
        pageLine = Self.pages(scrolled: scrolled, past: headerHeight - intoBar)
    }

    /// How much shows in the bar of something whose foot is `height` down the page.
    private static func shown(scrolled: Double, past height: Double) -> Double {
        min(max((scrolled - height + early) / fade, 0), 1)
    }

    /// How much of the page's own copy shows: it fades out over the `early` points before its copy in the bar
    /// starts to come in, so a page at rest anywhere shows one of the two, never both part way.
    private static func pages(scrolled: Double, past height: Double) -> Double {
        1 - min(max((scrolled - height + 2 * early) / early, 0), 1)
    }
}
