import Core
import Testing

/// How much of a tab's small title shows in the bar as its large one scrolls away under it. The distances are the
/// Home demo's (`stdOp` in design/export/app/home.dc.html), where the wordmark's row is 52 pt tall.
struct TabTitleRevealTests {
    @Test func atRestTheSmallTitleIsHidden() {
        #expect(TabTitleReveal(scrolled: 0, titleHeight: 52).small == 0)
    }

    /// It starts to show 8 pt before the large title has gone, and is whole 8 pt after.
    @Test(arguments: [(43.0, 0.0), (44, 0), (48, 0.25), (52, 0.5), (56, 0.75), (60, 1), (300, 1)])
    func itFadesInAsTheLargeTitleGoesUnderTheBar(scrolled: Double, small: Double) {
        #expect(TabTitleReveal(scrolled: scrolled, titleHeight: 52).small == small)
    }

    /// Pulled down past its top, a page still shows its large title.
    @Test func pulledDownItStaysHidden() {
        #expect(TabTitleReveal(scrolled: -80, titleHeight: 52).small == 0)
    }

    /// Before the large title has been measured there is nothing to have scrolled away.
    @Test func aTitleNotYetMeasuredShowsNoSmallOne() {
        #expect(TabTitleReveal(scrolled: 0, titleHeight: 0).small == 0)
        #expect(TabTitleReveal(scrolled: 40, titleHeight: 0).small == 0)
    }
}
