import Core
import Testing

struct BarEdgeTests {
    @Test func atRestTheBarShowsNoEdge() {
        #expect(!BarEdge.shows(scrolled: 0, rest: 0))
        #expect(!BarEdge.shows(scrolled: 38, rest: 38))
    }

    @Test func pulledDownTheBarShowsNoEdge() {
        #expect(!BarEdge.shows(scrolled: -120, rest: 0))
        #expect(!BarEdge.shows(scrolled: 20, rest: 38))
    }

    @Test func onceContentHasScrolledUnderTheBarItsEdgeShows() {
        #expect(BarEdge.shows(scrolled: 1, rest: 0))
        #expect(BarEdge.shows(scrolled: 39, rest: 38))
        #expect(BarEdge.shows(scrolled: 4_000, rest: 38))
    }

    @Test func aPageReportedAFractionPastRestIsAtRest() {
        #expect(!BarEdge.shows(scrolled: 38 + BarEdge.restTolerance, rest: 38))
        #expect(BarEdge.shows(scrolled: 38 + BarEdge.restTolerance + 0.1, rest: 38))
    }
}
