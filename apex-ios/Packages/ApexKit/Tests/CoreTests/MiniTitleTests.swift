import Core
import Testing

struct MiniTitleTests {
    @Test func atRestOrPulledDownTheBarShowsNoTitle() {
        #expect(!MiniTitle.shows(scrolled: 0))
        #expect(!MiniTitle.shows(scrolled: -120))
    }

    @Test func theTitleComesInOnlyOnceThePageHasScrolledPastTheDemosPoint() {
        #expect(!MiniTitle.shows(scrolled: MiniTitle.after))
        #expect(MiniTitle.shows(scrolled: MiniTitle.after + 0.5))
        #expect(MiniTitle.shows(scrolled: 4_000))
    }

    @Test func itComesInAtTheDemos56Points() {
        #expect(MiniTitle.after == 56)
    }
}
