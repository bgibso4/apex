import Core
import Testing

struct TitleRevealTests {
    @Test func atRestThePageShowsItsSmallTitleAlone() {
        let reveal = TitleReveal(scrolled: 38, rest: 38)

        #expect(reveal.large == 0)
        #expect(reveal.small == 1)
    }

    @Test func pullingDownBringsTheLargeTitleInOverThirtySixPoints() {
        #expect(TitleReveal(scrolled: 29, rest: 38).large == 0.25)
        #expect(TitleReveal(scrolled: 20, rest: 38).large == 0.5)
        #expect(TitleReveal(scrolled: 2, rest: 38).large == 1)
    }

    @Test func theSmallTitleHoldsForTwoPointsThenIsGoneByEighteen() {
        #expect(TitleReveal(scrolled: 36, rest: 38).small == 1)
        #expect(TitleReveal(scrolled: 28, rest: 38).small == 0.5)
        #expect(TitleReveal(scrolled: 20, rest: 38).small == 0)
    }

    @Test func pulledPastTheTopTheLargeTitleStaysAndTheSmallStaysGone() {
        let reveal = TitleReveal(scrolled: -120, rest: 38)

        #expect(reveal.large == 1)
        #expect(reveal.small == 0)
    }

    @Test func scrolledUpUnderTheBarNothingChanges() {
        #expect(TitleReveal(scrolled: 39, rest: 38) == TitleReveal(scrolled: 4_000, rest: 38))
        #expect(TitleReveal(scrolled: 4_000, rest: 38) == TitleReveal(scrolled: 38, rest: 38))
    }

    @Test func aPageNotMeasuredYetShowsItsSmallTitle() {
        #expect(TitleReveal(scrolled: 0, rest: 0) == TitleReveal(scrolled: 38, rest: 38))
    }
}
