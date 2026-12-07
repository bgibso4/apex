import Core
import Testing

/// How much of a tab's small title, and of the line under it, shows in the bar as the large ones scroll away under
/// it. The distances are the Home demo's (`stdOp` in design/export/app/home.dc.html), where the wordmark's row is
/// 52 pt tall; the header here is that row and a 19 pt line under it.
struct TabTitleRevealTests {
    private func reveal(scrolled: Double) -> TabTitleReveal {
        TabTitleReveal(scrolled: scrolled, titleHeight: 52, headerHeight: 71)
    }

    @Test func atRestTheBarShowsNeither() {
        #expect(reveal(scrolled: 0).small == 0)
        #expect(reveal(scrolled: 0).line == 0)
    }

    /// The bar's dark band comes in over the first 30 pt the page scrolls, as the Home demo's edge does (`stdEdge`):
    /// whole well before the small title shows, so the title and its line are never drawn over the content's own
    /// text (Ben, 2026-12-04: "It's also quite hard to see that line"). Pulled down, it shows nothing.
    @Test(arguments: [(-20.0, 0.0), (0, 0), (15, 0.5), (30, 1), (300, 1)])
    func theBandComesInOverTheFirst30Points(scrolled: Double, band: Double) {
        #expect(TabTitleReveal(scrolled: scrolled, titleHeight: 52, headerHeight: 71, intoBar: 12).band == band)
    }

    @Test func theBandIsWholeBeforeTheSmallTitleStarts() {
        let shown = TabTitleReveal(scrolled: 32, titleHeight: 52, headerHeight: 71, intoBar: 12)
        #expect(shown.small == 0)
        #expect(shown.band == 1)
    }

    /// It starts to show 8 pt before the large title has gone, and is whole 8 pt after.
    @Test(arguments: [(43.0, 0.0), (44, 0), (48, 0.25), (52, 0.5), (56, 0.75), (60, 1), (300, 1)])
    func theSmallTitleFadesInAsTheLargeOneGoesUnderTheBar(scrolled: Double, small: Double) {
        #expect(reveal(scrolled: scrolled).small == small)
    }

    /// The line comes in the same way once the page's own has scrolled away, so it is never read twice (Ben,
    /// 2026-11-30: "we might want to put the subheader there as well").
    @Test(arguments: [(52.0, 0.0), (63, 0), (67, 0.25), (71, 0.5), (75, 0.75), (79, 1), (300, 1)])
    func theLineFadesInAsThePagesOwnGoesUnderTheBar(scrolled: Double, line: Double) {
        #expect(reveal(scrolled: scrolled).line == line)
    }

    /// A page that starts 12 pt into the bar, above its foot, has its large title under the bar 12 pt sooner, and the small
    /// one comes in that much sooner with it: counted from the page's top, the large title went under the bar
    /// before anything showed at its centre (Ben's phone, 2026-12-01).
    @Test(arguments: [(31.0, 0.0, 0.0), (32, 0, 0), (40, 0.5, 0), (48, 1, 0), (51, 1, 0), (59, 1, 0.5), (67, 1, 1)])
    func aPageStartingUnderTheBarCountsFromTheBarsFoot(scrolled: Double, small: Double, line: Double) {
        let shown = TabTitleReveal(scrolled: scrolled, titleHeight: 52, headerHeight: 71, intoBar: 12)
        #expect(shown.small == small)
        #expect(shown.line == line)
    }

    /// A title that starts in the bar (`TabPage`'s `.barTop`, Workout complete) is counted from the bar's top, the page
    /// 4 pt under it: whole at rest, though it lies in the bar's row, and giving way to the small one only as it scrolls
    /// up past the status bar's foot, near where the live demo swaps them (30 pt in).
    @Test(arguments: [
        (0.0, 1.0, 0.0), (32, 1, 0), (36, 0.5, 0), (40, 0, 0), (44, 0, 0.25), (48, 0, 0.5), (56, 0, 1),
    ])
    func aTitleAtTheBarsTopIsWholeAtRestAndGoesPastTheBarsTop(scrolled: Double, large: Double, small: Double) {
        let shown = TabTitleReveal(scrolled: scrolled, titleHeight: 44, headerHeight: 44, intoBar: -4)
        #expect(shown.large == large)
        #expect(shown.small == small)
    }

    /// Over a title that starts in the bar the band comes in with the small title, not over the first 30 pt: the large
    /// title lies under the band, which would dim it before the small one shows (the live demo's bar gradient is the
    /// small title's own layer, `sumBarOp`).
    @Test(arguments: [(0.0, 0.0), (30, 0), (40, 0), (48, 0.5), (56, 1), (300, 1)])
    func overATitleInTheBarTheBandComesInWithTheSmallTitle(scrolled: Double, band: Double) {
        let shown = TabTitleReveal(
            scrolled: scrolled, titleHeight: 44, headerHeight: 44, intoBar: -4, titleInBar: true
        )
        #expect(shown.band == band)
        #expect(shown.band == shown.small)
    }

    /// Only one copy of each is ever seen: the page's own has faded out whole before the bar's starts to come in, so
    /// a page that comes to rest part way (a short Home at its end) never shows two lines or two titles (Ben,
    /// 2026-12-01: "weirdly not centered"). The page's fades over the 8 pt before the bar's starts.
    @Test(arguments: [
        (0.0, 1.0, 1.0), (24, 1, 1), (28, 0.5, 1), (32, 0, 1), (43, 0, 1), (47, 0, 0.5), (51, 0, 0), (59, 0, 0),
    ])
    func thePagesOwnHasGoneBeforeTheBarsComes(scrolled: Double, large: Double, pageLine: Double) {
        let shown = TabTitleReveal(scrolled: scrolled, titleHeight: 52, headerHeight: 71, intoBar: 12)
        #expect(shown.large == large)
        #expect(shown.pageLine == pageLine)
        #expect(shown.large == 0 || shown.small == 0)
        #expect(shown.pageLine == 0 || shown.line == 0)
    }

    /// Before the header has been measured the page shows its own title and line.
    @Test func unmeasuredThePageShowsItsOwn() {
        let shown = TabTitleReveal(scrolled: 0, titleHeight: 0, headerHeight: 0)
        #expect(shown.large == 1)
        #expect(shown.pageLine == 1)
    }

    /// Pulled down past its top, a page still shows its large title and its line.
    @Test func pulledDownTheBarShowsNeither() {
        #expect(reveal(scrolled: -80).small == 0)
        #expect(reveal(scrolled: -80).line == 0)
    }

    /// Before the header has been measured there is nothing to have scrolled away.
    @Test func aHeaderNotYetMeasuredShowsNothingInTheBar() {
        #expect(TabTitleReveal(scrolled: 0, titleHeight: 0, headerHeight: 0) == reveal(scrolled: 0))
        #expect(TabTitleReveal(scrolled: 40, titleHeight: 0, headerHeight: 0) == reveal(scrolled: 0))
    }

    /// A tab with no line under its title: the header is the title's row, and the bar's line is never drawn.
    @Test func withNoLineTheSmallTitleIsAsBefore() {
        #expect(TabTitleReveal(scrolled: 56, titleHeight: 52, headerHeight: 52).small == 0.75)
    }
}
