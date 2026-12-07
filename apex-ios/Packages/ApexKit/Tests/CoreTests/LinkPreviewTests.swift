import Core
import Foundation
import Testing

/// What a link's preview is made of (Ben's pick, 2026-12-07, issue 383): the page's own title, else Apple's; Apple's
/// picture. A fetch fails only when both came back with nothing.
struct LinkPreviewTests {
    private static let picture = Data([1, 2, 3])
    private static let apple = LinkPreview(title: "jawed", image: picture)

    @Test func thePagesTitleWinsAndApplesPictureStays() {
        #expect(
            LinkPreview(pageTitle: "Me at the zoo", system: Self.apple)
                == LinkPreview(title: "Me at the zoo", image: Self.picture))
    }

    @Test func withoutThePagesTitleApplesStays() {
        #expect(LinkPreview(pageTitle: nil, system: Self.apple) == Self.apple)
    }

    @Test func whenAppleFailsThePagesTitleStillComesWithNoPicture() {
        #expect(LinkPreview(pageTitle: "Squat", system: nil) == LinkPreview(title: "Squat", image: nil))
    }

    @Test func whenBothFailThereIsNoPreview() {
        #expect(LinkPreview(pageTitle: nil, system: nil) == nil)
    }
}
