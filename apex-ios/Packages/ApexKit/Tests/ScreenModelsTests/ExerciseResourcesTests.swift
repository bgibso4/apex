import Core
import Foundation
import ScreenModels
import Store
import TestSupport
import Testing
import Training

/// Exercise detail's Resources (exercise-detail-notes, "Resources"; Add link's short sheet): links added,
/// edited, removed with Undo, each titled from its address while nothing is fetched (NEEDS BEN).
struct ExerciseResourcesTests: ProgressTesting {
    let fixture: LiveFixture

    init() throws {
        fixture = try LiveFixture()
        try fixture.store.startRun(of: "pillars", on: day("2026-08-03"))
    }

    private func detail(_ storage: (any AppStorage)? = nil) throws -> ExerciseDetailModel {
        let squat = try #require(try Program.sample("pillars").mainLifts.first { $0.lift.id == "back-squat" }?.lift)
        return home(storage).programs.exerciseDetail(of: squat)
    }

    @Test func anAddressIsKeptWithAScheme() {
        #expect(ResourceLink.address(" youtu.be/abc ") == "https://youtu.be/abc")
        #expect(ResourceLink.address("http://a.com/x") == "http://a.com/x")
        #expect(ResourceLink.address("not a link") == nil)
        #expect(ResourceLink.address("squat") == nil)
        #expect(ResourceLink.address("ftp://a.com") == nil)
        #expect(ResourceLink.address("") == nil)
    }

    @Test func aTitleIsMadeFromTheSiteItKnowsElseTheSitesAddress() {
        #expect(ResourceLink.title(of: "https://www.instagram.com/reel/C9x") == "Instagram reel")
        #expect(ResourceLink.title(of: "https://www.tiktok.com/@a/video/1") == "TikTok video")
        #expect(ResourceLink.title(of: "https://youtu.be/abc") == "YouTube video")
        #expect(ResourceLink.title(of: "https://m.youtube.com/watch?v=1") == "YouTube video")
        #expect(ResourceLink.title(of: "https://www.strongerbyscience.com/squat") == "strongerbyscience.com")
        #expect(ResourceLink.source(of: "https://www.instagram.com/reel/C9x") == "instagram.com/reel/C9x")
    }

    @Test func addLinkOpensASheetWhoseTickKeepsTheLink() throws {
        let model = try detail()
        #expect(model.links.isEmpty && model.linkBeingAdded == nil)
        model.openAddLink()
        #expect(model.linkBeingAdded?.isEmpty == true && !model.canAddLink)
        model.linkBeingAdded = "youtu.be/abc"
        #expect(model.canAddLink)
        model.addLink()
        #expect(model.linkBeingAdded == nil)
        #expect(model.links.map(\.title) == ["YouTube video"])
        #expect(model.links.map(\.address) == ["https://youtu.be/abc"])
    }

    @Test func editLinkChangesItsTitleAndAddressInPlace() throws {
        let model = try detail()
        for address in ["a.com", "b.com"] {
            fixture.clock.now += 1
            model.openAddLink()
            model.linkBeingAdded = address
            model.addLink()
        }
        model.openEdit(try #require(model.links.first))
        model.linkBeingEdited?.title = " Bracing cues "
        model.linkBeingEdited?.address = "c.com"
        model.saveLink()
        #expect(model.links.map(\.title) == ["Bracing cues", "b.com"])
        #expect(model.links.first?.address == "https://c.com")
        model.openEdit(try #require(model.links.first))
        model.linkBeingEdited?.title = " "
        model.linkBeingEdited?.address = "no address"
        // An address that is no web address greys ✓: nothing is kept and the sheet stays.
        #expect(!model.canSaveLink)
        model.saveLink()
        #expect(model.linkBeingEdited != nil && model.links.first?.title == "Bracing cues")
        model.linkBeingEdited?.address = "c.com"
        #expect(model.canSaveLink)
        model.saveLink()
        #expect(model.links.first?.title == "c.com" && model.links.first?.address == "https://c.com")
    }

    /// The line under the card shows while there are links and the menu was never used; using it keeps that, so a
    /// page opened after has no line.
    @Test func theHintGoesForGoodOnceTheMenuIsUsed() throws {
        let model = try detail()
        #expect(!model.showsLinkHint)
        model.openAddLink()
        model.linkBeingAdded = "a.com"
        model.addLink()
        #expect(model.showsLinkHint)
        model.linkMenuUsed()
        #expect(!model.showsLinkHint)
        #expect(try !detail().showsLinkHint)
        #expect(try fixture.store.hasSeenLinkHint())
    }

    @Test func removeTakesItAtOnceAndUndoPutsItBackInItsPlace() throws {
        let model = try detail()
        for address in ["a.com", "b.com"] {
            fixture.clock.now += 1
            model.openAddLink()
            model.linkBeingAdded = address
            model.addLink()
        }
        model.remove(try #require(model.links.first))
        #expect(model.links.map(\.title) == ["b.com"])
        #expect(model.removedLink?.title == "a.com")
        model.undoRemove()
        #expect(model.removedLink == nil)
        #expect(model.links.map(\.title) == ["a.com", "b.com"])
    }

    @Test func aWriteThatFailsIsSaidAndTheFieldStays() throws {
        let failing = FailingStorage(fixture.store)
        let model = try detail(failing)
        failing.failsWrites = true
        model.openAddLink()
        model.linkBeingAdded = "a.com"
        model.addLink()
        #expect(model.writeFailure != nil && model.linkBeingAdded == "a.com" && model.links.isEmpty)
    }

    /// Edit link is a sheet: an edit that could not be kept is said over it, and it stays with what was typed.
    @Test func anEditThatFailsIsSaidAndTheSheetStays() throws {
        let failing = FailingStorage(fixture.store)
        let model = try detail(failing)
        model.openAddLink()
        model.linkBeingAdded = "a.com"
        model.addLink()
        failing.failsWrites = true
        model.openEdit(try #require(model.links.first))
        model.linkBeingEdited?.address = "b.com"
        model.saveLink()
        #expect(model.writeFailure != nil)
        #expect(model.linkBeingEdited?.address == "b.com")
        #expect(model.links.map(\.address) == ["https://a.com"])
    }

    /// The Title wraps on two lines but is one: a return typed in it keeps the edit, as the keyboard's Done would.
    @Test func aReturnTypedInTheTitleKeepsTheEdit() throws {
        let model = try detail()
        model.openAddLink()
        model.linkBeingAdded = "a.com"
        model.addLink()
        model.openEdit(try #require(model.links.first))
        model.typeLinkTitle("Bracing")
        #expect(model.linkBeingEdited?.title == "Bracing")
        model.typeLinkTitle("Bracing\n")
        #expect(model.linkBeingEdited == nil)
        #expect(model.links.map(\.title) == ["Bracing"])
    }

    /// Written after the sheet closed, a title opens nothing.
    @Test func aTitleTypedAfterTheSheetClosedChangesNothing() throws {
        let model = try detail()
        model.typeLinkTitle("Late")
        #expect(model.linkBeingEdited == nil)
    }

    @Test func aReadOfTheLinksThatFailsIsShownAsAFailure() throws {
        let failing = FailingStorage(fixture.store)
        failing.failsReads = true
        let model = try detail(failing)
        guard case .failed = model.page else {
            Issue.record("A failed read showed a page")
            return
        }
    }

    /// A field writes once more as it leaves (the Note sheet, Ben, 2026-12-03): the typed link, written after the
    /// sheet closed, opens nothing.
    @Test func aLinkTypedAfterTheSheetClosedOpensNothing() throws {
        let model = try detail()
        model.openAddLink()
        model.typeLink("youtube.com/watch?v=1")
        #expect(model.linkBeingAdded == "youtube.com/watch?v=1")

        model.linkBeingAdded = nil  // The sheet closed: close, a swipe down or a tap outside.
        model.typeLink("youtube.com/watch?v=1")

        #expect(model.linkBeingAdded == nil)
    }

    /// Paste (issue 357): what was copied goes in trimmed. Text that is no web address still goes in, so he can fix
    /// it; ✓ stays grey until he does.
    @Test func pastePutsWhatWasCopiedInTheFieldTrimmed() throws {
        let model = try detail()
        model.openAddLink()
        model.pasteLink(" youtu.be/abc\n")
        #expect(model.linkBeingAdded == "youtu.be/abc" && model.canAddLink)
        model.pasteLink("https://www.strongerbyscience.com/squat")
        #expect(model.linkBeingAdded == "https://www.strongerbyscience.com/squat")
        model.pasteLink("squat cues")
        #expect(model.linkBeingAdded == "squat cues" && !model.canAddLink)
    }

    /// Edit link's Paste goes into its address, the title left as it is.
    @Test func editLinksPasteChangesTheAddress() throws {
        let model = try detail()
        model.openAddLink()
        model.linkBeingAdded = "a.com"
        model.addLink()
        model.openEdit(try #require(model.links.first))
        model.pasteLink("https://b.com/x")
        #expect(model.linkBeingEdited?.address == "https://b.com/x" && model.linkBeingEdited?.title == "a.com")
    }

    /// A paste that lands after the sheet closed opens nothing.
    @Test func aPasteAfterTheSheetClosedOpensNothing() throws {
        let model = try detail()
        model.pasteLink("https://a.com")
        #expect(model.linkBeingAdded == nil && model.linkBeingEdited == nil)
    }
}
