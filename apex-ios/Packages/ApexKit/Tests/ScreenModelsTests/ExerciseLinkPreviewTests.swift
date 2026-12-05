import Core
import Foundation
import ScreenModels
import Store
import TestSupport
import Testing
import Training

/// Link previews in Resources (APEX README, "Link previews"; Ben's pick A, 2026-12-04): fetched once, half a second
/// after the address stops changing in Add link or Edit link, never on opening; ✓ works before the fetch returns; a
/// late title never overwrites one he typed; a failure leaves today's row. The fetcher is the stand-in, the half
/// second a gate the test opens.
@MainActor
struct ExerciseLinkPreviewTests: ProgressTesting {
    let fixture: LiveFixture
    private let gate = Gate()
    private let squats = LinkPreview(title: "Pause squats", image: Data([0xFF, 0xD8, 1]))
    private let bench = LinkPreview(title: "Bench arch", image: Data([0xFF, 0xD8, 2]))

    init() throws {
        fixture = try LiveFixture()
        try fixture.store.startRun(of: "pillars", on: day("2026-08-03"))
    }

    private func detail(_ answers: [String: LinkPreview]) throws -> (ExerciseDetailModel, FixedLinkPreviews) {
        let previews = FixedLinkPreviews(answers)
        let programs = home().programs
        programs.linkPreviews = previews
        programs.previewWait = gate.wait
        let squat = try #require(try Program.sample("pillars").mainLifts.first { $0.lift.id == "back-squat" }?.lift)
        return (programs.exerciseDetail(of: squat), previews)
    }

    @Test func theAddressIsFetchedOnceItStopsChanging() async throws {
        let (model, previews) = try detail(["https://youtu.be/ab": squats])
        model.openAddLink()
        model.typeLink("youtu.be/a")
        model.typeLink("youtu.be/ab")
        #expect(model.sheetPreview?.isFetching == true && model.addLinkTitle.isEmpty)
        #expect(previews.asked.isEmpty)

        gate.open()
        await until { model.sheetPreview?.isFetching == false }

        #expect(previews.asked == [URL(string: "https://youtu.be/ab")])
        #expect(model.sheetPreview?.image == squats.image && model.sheetPreview?.showsPlay == true)
        #expect(model.addLinkTitle == "Pause squats")
    }

    @Test func whatIsNoWebAddressIsNeverFetched() async throws {
        let (model, previews) = try detail([:])
        model.openAddLink()
        model.typeLink("squat")
        #expect(model.sheetPreview == nil)
        gate.open()
        await settle()
        #expect(previews.asked.isEmpty)
    }

    @Test func pasteFetchesAsTypingDoes() async throws {
        let (model, previews) = try detail(["https://youtu.be/ab": squats])
        model.openAddLink()
        model.pasteLink("youtu.be/ab\n")
        gate.open()
        await until { model.sheetPreview?.isFetching == false }
        #expect(previews.asked == [URL(string: "https://youtu.be/ab")])
    }

    @Test func tickAfterTheFetchKeepsItsPictureAndTitle() async throws {
        let (model, _) = try detail(["https://youtu.be/ab": squats])
        model.openAddLink()
        model.typeLink("youtu.be/ab")
        gate.open()
        await until { model.sheetPreview?.isFetching == false }
        model.addLink()

        let link = try #require(model.links.first)
        #expect(link.title == "Pause squats" && link.image == squats.image && model.fetchingLinks.isEmpty)
        #expect(model.sheetPreview == nil)
    }

    /// README: "✓ works before the fetch returns: the row shows the address, then fades to the real title".
    @Test func tickBeforeTheFetchReturnsShowsTheAddressThenTheTitle() async throws {
        let (model, _) = try detail(["https://youtu.be/ab": squats])
        model.openAddLink()
        model.typeLink("youtu.be/ab")
        model.addLink()

        let pending = try #require(model.links.first)
        #expect(model.linkBeingAdded == nil && model.fetchingLinks == [pending.id])
        let row = model.row(pending)
        #expect(row.title == "youtu.be/ab" && row.line == "YouTube" && row.isFetching && row.image == nil)

        gate.open()
        await until { model.fetchingLinks.isEmpty }

        let fetched = try #require(model.links.first)
        #expect(fetched.title == "Pause squats" && fetched.image == squats.image)
        let landed = LinkRow(
            title: "Pause squats", line: "YouTube", image: squats.image, isFetching: false, showsPlay: true)
        #expect(model.row(fetched) == landed)
    }

    @Test func aTitleTypedInTheSheetIsNeverOverwritten() async throws {
        let (model, _) = try detail(["https://youtu.be/ab": squats])
        model.openAddLink()
        model.typeLink("youtu.be/ab")
        model.typeAddLinkTitle("Bracing cues")
        model.addLink()
        gate.open()
        await until { model.fetchingLinks.isEmpty }

        let link = try #require(model.links.first)
        #expect(link.title == "Bracing cues" && link.image == squats.image)
    }

    /// A field writes its text once more as it is left: a Title write that changes nothing is not typing, so the
    /// page's title still arrives (the second agent's review, 2026-12-05).
    @Test func aTitleFieldLeftUnchangedStillTakesThePagesTitle() async throws {
        let (model, _) = try detail(["https://youtu.be/ab": squats])
        model.openAddLink()
        model.typeLink("youtu.be/ab")
        model.typeAddLinkTitle(model.addLinkTitle)
        gate.open()
        await until { model.sheetPreview?.isFetching == false }
        #expect(model.addLinkTitle == "Pause squats")
        model.addLink()
        await until { model.fetchingLinks.isEmpty }
        #expect(model.links.first?.title == "Pause squats")
    }

    @Test func editLinksTitleLeftUnchangedFollowsTheNewPage() async throws {
        let (model, _) = try detail(["https://youtu.be/cd": bench])
        try fixture.store.addLink(to: "back-squat", address: "https://youtu.be/ab", title: "YouTube video")
        model.storageChanged()
        model.appear()
        model.openEdit(try #require(model.links.first))
        model.typeLinkTitle(try #require(model.linkBeingEdited?.title))
        model.linkBeingEdited?.address = "youtu.be/cd"
        gate.open()
        await until { model.sheetPreview?.isFetching == false }
        #expect(model.linkBeingEdited?.title == "Bench arch")
    }

    /// A failure (offline, a timeout, a page that says nothing) shows no error: the row is today's.
    @Test func aFailedFetchLeavesTodaysRow() async throws {
        let (model, _) = try detail([:])
        model.openAddLink()
        model.typeLink("youtu.be/ab")
        gate.open()
        await until { model.sheetPreview?.isFetching == false }
        #expect(model.sheetPreview?.image == nil && model.addLinkTitle == "YouTube video")
        model.addLink()

        let link = try #require(model.links.first)
        #expect(model.writeFailure == nil && link.previewFetched != nil)
        let today = LinkRow(
            title: "YouTube video", line: "youtu.be/ab", image: nil, isFetching: false, showsPlay: false)
        #expect(model.row(link) == today)
    }

    @Test func closingTheSheetFetchesNothing() async throws {
        let (model, previews) = try detail(["https://youtu.be/ab": squats])
        model.openAddLink()
        model.typeLink("youtu.be/ab")
        model.linkBeingAdded = nil
        gate.open()
        await settle()
        #expect(previews.asked.isEmpty && model.sheetPreview == nil)
    }

    /// Opening Resources, or a link's Edit link, never fetches: a link kept before previews keeps today's row.
    @Test func openingNeverFetches() async throws {
        try fixture.store.addLink(to: "back-squat", address: "https://youtu.be/ab", title: "YouTube video")
        let (model, previews) = try detail(["https://youtu.be/ab": squats])
        let link = try #require(model.links.first)
        model.openEdit(link)
        gate.open()
        await settle()
        #expect(previews.asked.isEmpty)
        #expect(model.sheetPreview?.isFetching == false && model.sheetPreview?.image == nil)
    }

    /// An imported link keeps the old app's address as it was written, with no scheme: Edit link reads it as the same
    /// address, so opening fetches nothing and ✓ keeps his title (review of the link previews PR).
    @Test func editLinkOnAnAddressWithNoSchemeNeverFetches() async throws {
        try fixture.store.addLink(to: "back-squat", address: "youtu.be/ab", title: "Bracing cues")
        let (model, previews) = try detail(["https://youtu.be/ab": squats])
        model.openEdit(try #require(model.links.first))
        gate.open()
        await settle()
        #expect(previews.asked.isEmpty && model.sheetPreview?.isFetching == false)
        model.saveLink()
        #expect(model.links.first?.title == "Bracing cues")
    }

    /// Edit link to another address fetches that page (NEEDS BEN, the default): its picture, and its title while
    /// he has not typed one in the sheet.
    @Test func editLinkToAnotherAddressFetchesItAgain() async throws {
        let (model, previews) = try detail(["https://youtu.be/ab": squats, "https://youtu.be/cd": bench])
        model.openAddLink()
        model.typeLink("youtu.be/ab")
        gate.open()
        await until { model.sheetPreview?.isFetching == false }
        model.addLink()
        model.openEdit(try #require(model.links.first))
        #expect(model.sheetPreview?.image == squats.image)

        model.linkBeingEdited?.address = "youtu.be/cd"
        gate.open()
        await until { model.sheetPreview?.isFetching == false }
        #expect(model.linkBeingEdited?.title == "Bench arch")
        model.saveLink()

        let link = try #require(model.links.first)
        #expect(link.title == "Bench arch" && link.image == bench.image && link.address == "https://youtu.be/cd")
        #expect(previews.asked.map(\.absoluteString) == ["https://youtu.be/ab", "https://youtu.be/cd"])
    }

    @Test func editLinkSavedBeforeTheFetchKeepsATitleHeTyped() async throws {
        let (model, _) = try detail(["https://youtu.be/cd": bench])
        try fixture.store.addLink(to: "back-squat", address: "https://youtu.be/ab", title: "YouTube video")
        model.storageChanged()
        model.appear()
        model.openEdit(try #require(model.links.first))
        model.linkBeingEdited?.address = "youtu.be/cd"
        model.typeLinkTitle("Mine")
        model.saveLink()
        gate.open()
        await until { model.fetchingLinks.isEmpty }

        let link = try #require(model.links.first)
        #expect(link.title == "Mine" && link.image == bench.image)
    }

    @Test func editLinkSavedBeforeTheFetchTakesTheNewPagesTitle() async throws {
        let (model, _) = try detail(["https://youtu.be/cd": bench])
        try fixture.store.addLink(to: "back-squat", address: "https://youtu.be/ab", title: "Old page")
        model.storageChanged()
        model.appear()
        model.openEdit(try #require(model.links.first))
        model.linkBeingEdited?.address = "youtu.be/cd"
        model.saveLink()
        #expect(model.links.first?.title == "YouTube video")
        gate.open()
        await until { model.fetchingLinks.isEmpty }
        #expect(model.links.first?.title == "Bench arch")
    }

    /// The play mark is a video site's, over its picture: none on a plain site's picture, nor on the link tile.
    @Test func thePlayMarkIsAVideoSitesPicturesOnly() throws {
        let (model, _) = try detail([:])
        func row(_ address: String, title: String, image: Data?) -> LinkRow {
            model.row(
                ExerciseLink(
                    id: UUID(),
                    exerciseID: "back-squat",
                    address: address,
                    title: title,
                    added: .now,
                    image: image,
                    previewFetched: .now
                ))
        }
        let picture = Data([1])
        #expect(row("https://www.instagram.com/reel/x", title: "Knees out", image: picture).showsPlay)
        #expect(row("https://www.tiktok.com/@a/video/1", title: "Warm-up", image: picture).showsPlay)
        #expect(!row("https://www.youtube.com/watch?v=1", title: "YouTube video", image: nil).showsPlay)
        let site = row("https://www.strongerbyscience.com/squat", title: "How to squat", image: picture)
        #expect(!site.showsPlay && site.line == "strongerbyscience.com")
    }

    /// Until `condition` holds, or a thousand turns of the main actor have passed.
    private func until(_ condition: () -> Bool) async {
        for _ in 0..<1000 where !condition() { await Task.yield() }
    }

    /// A hundred turns of the main actor: for what must not happen.
    private func settle() async {
        for _ in 0..<100 { await Task.yield() }
    }
}

/// The half second after typing stops, held until the test opens it, and over at once from then on; a wait
/// cancelled meanwhile then throws.
@MainActor
private final class Gate {
    private var held: [CheckedContinuation<Void, Never>] = []
    private var isOpen = false

    var wait: @Sendable (Duration) async throws -> Void {
        { [self] _ in
            await hold()
            try Task.checkCancellation()
        }
    }

    private func hold() async {
        guard !isOpen else { return }
        await withCheckedContinuation { held.append($0) }
    }

    func open() {
        isOpen = true
        let released = held
        held = []
        for continuation in released { continuation.resume() }
    }
}
