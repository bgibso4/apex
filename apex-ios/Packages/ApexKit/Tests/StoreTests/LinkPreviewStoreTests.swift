import Core
import Foundation
import GRDB
import Testing
import Training

@testable import Store

/// A link's preview (migration `v27`; plan `link-previews`, Ben's pick A, 2026-12-04): its picture kept as a file
/// beside the database, the moment it was fetched in `exercise_link.fetched_at`, the page's title in the link's own
/// title while that is still the one made from its address.
struct LinkPreviewStoreTests {
    private static let picture = Data([0xFF, 0xD8, 0xFF, 0xE0, 1, 2, 3])
    private static let other = Data([0xFF, 0xD8, 0xFF, 0xE0, 4, 5, 6])

    @Test func aPreviewKeepsItsPictureAndTheMomentItWasFetched() throws {
        let store = try Store(.inMemory, now: { .fixture })
        let id = try store.addLink(to: "back-squat", address: "https://youtu.be/a", title: "YouTube video")
        #expect(try store.links(of: "back-squat").first?.image == nil)
        #expect(try store.links(of: "back-squat").first?.previewFetched == nil)

        try store.keepPreview(
            LinkPreview(title: "Pause squats", image: Self.picture),
            of: id,
            at: "https://youtu.be/a",
            replacingTitle: "YouTube video")

        let link = try #require(try store.links(of: "back-squat").first)
        #expect(link.image == Self.picture && link.title == "Pause squats" && link.previewFetched == .fixture)
    }

    /// Ben's own title is never overwritten by a fetch that lands late (README: "✓ works before the fetch returns").
    @Test func aTitleHeEditedIsKept() throws {
        let store = try Store(.inMemory)
        let id = try store.addLink(to: "back-squat", address: "https://youtu.be/a", title: "YouTube video")
        try store.editLink(id, address: "https://youtu.be/a", title: "Bracing cues")
        try store.keepPreview(
            LinkPreview(title: "Pause squats", image: Self.picture),
            of: id,
            at: "https://youtu.be/a",
            replacingTitle: "YouTube video")
        let link = try #require(try store.links(of: "back-squat").first)
        #expect(link.title == "Bracing cues" && link.image == Self.picture)
    }

    /// A fetch that found nothing is kept as fetched: the row stays today's row.
    @Test func aFetchThatFoundNothingIsKeptAsFetchedAndChangesNothingElse() throws {
        let store = try Store(.inMemory)
        let id = try store.addLink(to: "back-squat", address: "https://youtu.be/a", title: "YouTube video")
        try store.keepPreview(
            LinkPreview(title: "  ", image: nil), of: id, at: "https://youtu.be/a", replacingTitle: "YouTube video")
        let link = try #require(try store.links(of: "back-squat").first)
        #expect(link.title == "YouTube video" && link.image == nil && link.previewFetched != nil)
    }

    /// A fetch for an address the link no longer has (Edit link changed it meanwhile), or for a link gone, keeps
    /// nothing.
    @Test func aPreviewOfAnOldAddressOrARemovedLinkKeepsNothing() throws {
        let folder = TemporaryFolder()
        defer { folder.remove() }
        let store = try Store(.file(folder.database))
        let id = try store.addLink(to: "back-squat", address: "https://youtu.be/a", title: "YouTube video")
        try store.editLink(id, address: "https://youtu.be/b", title: "YouTube video")
        try store.keepPreview(
            LinkPreview(title: "Old", image: Self.picture),
            of: id,
            at: "https://youtu.be/a",
            replacingTitle: "YouTube video")
        let link = try #require(try store.links(of: "back-squat").first)
        #expect(link.title == "YouTube video" && link.image == nil && link.previewFetched == nil)

        try store.removeLink(id)
        try store.keepPreview(
            LinkPreview(title: "Late", image: Self.picture),
            of: id,
            at: "https://youtu.be/b",
            replacingTitle: "YouTube video")
        #expect(try pictures(in: folder).isEmpty)
    }

    /// Edit link with another address: the old page's picture and fetch are let go, its title as he left it.
    @Test func anEditToAnotherAddressLetsThePreviewGo() throws {
        let store = try Store(.inMemory)
        let id = try store.addLink(to: "back-squat", address: "https://youtu.be/a", title: "YouTube video")
        try store.keepPreview(
            LinkPreview(title: nil, image: Self.picture), of: id, at: "https://youtu.be/a", replacingTitle: "x")
        try store.editLink(id, address: "https://youtu.be/a", title: "Cues")
        #expect(try store.links(of: "back-squat").first?.image == Self.picture)
        try store.editLink(id, address: "https://youtu.be/b", title: "Cues")
        let link = try #require(try store.links(of: "back-squat").first)
        #expect(link.image == nil && link.previewFetched == nil)
    }

    /// The picture is a file beside the database, named for the link: the database stays small for the backup copy.
    @Test func thePictureIsAFileBesideTheDatabase() throws {
        let folder = TemporaryFolder()
        defer { folder.remove() }
        let store = try Store(.file(folder.database))
        let id = try store.addLink(to: "back-squat", address: "https://youtu.be/a", title: "YouTube video")
        try store.keepPreview(
            LinkPreview(title: nil, image: Self.picture), of: id, at: "https://youtu.be/a", replacingTitle: "x")
        #expect(try pictures(in: folder) == ["\(Stored.id(id)).jpg"])
        let stored = try store.queue.read { database in
            try String.fetchOne(database, sql: "SELECT image_file FROM exercise_link")
        }
        #expect(stored == "\(Stored.id(id)).jpg")
    }

    /// Remove keeps the file while Undo can bring the link back; Undo finds its picture.
    @Test func undoBringsTheLinkBackWithItsPicture() throws {
        let folder = TemporaryFolder()
        defer { folder.remove() }
        let store = try Store(.file(folder.database))
        let id = try store.addLink(to: "back-squat", address: "https://youtu.be/a", title: "YouTube video")
        try store.keepPreview(
            LinkPreview(title: "Pause squats", image: Self.picture),
            of: id,
            at: "https://youtu.be/a",
            replacingTitle: "YouTube video")
        let link = try #require(try store.links(of: "back-squat").first)
        try store.removeLink(id)
        try store.restoreLink(link)
        #expect(try store.links(of: "back-squat") == [link])
    }

    /// Opening the database sweeps away a picture whose link is gone, and only that.
    @Test func openingSweepsAwayPicturesWithNoLink() throws {
        let folder = TemporaryFolder()
        defer { folder.remove() }
        let store = try Store(.file(folder.database))
        let kept = try store.addLink(to: "back-squat", address: "https://youtu.be/a", title: "YouTube video")
        let gone = try store.addLink(to: "back-squat", address: "https://youtu.be/b", title: "YouTube video")
        for id in [kept, gone] {
            let address = try #require(try store.links(of: "back-squat").first { $0.id == id }?.address)
            try store.keepPreview(
                LinkPreview(title: nil, image: Self.picture), of: id, at: address, replacingTitle: "x")
        }
        try store.removeLink(gone)
        #expect(try pictures(in: folder).count == 2)

        _ = try Store(.file(folder.database))

        #expect(try pictures(in: folder) == ["\(Stored.id(kept)).jpg"])
    }

    /// A sweep that fails (here the pictures' folder is a file, so it cannot be listed) never keeps the database
    /// from opening: the sweep only tidies (the second agent's review, 2026-12-05).
    @Test func aSweepThatFailsStillOpensTheDatabase() throws {
        let folder = TemporaryFolder()
        defer { folder.remove() }
        _ = try Store(.file(folder.database)).addLink(
            to: "back-squat", address: "https://youtu.be/a", title: "YouTube video")
        let previews = Store.previewsFolder(of: folder.database)
        // try?: there may be no folder yet; the next line needs none.
        try? FileManager.default.removeItem(at: previews)
        try Data([1]).write(to: previews)

        let store = try Store(.file(folder.database))

        #expect(try store.links(of: "back-squat").count == 1)
    }

    /// A database restored without its pictures (the backup copy has none) shows the link tile, not a failure.
    @Test func aPictureMissingFromItsFolderReadsAsNoPicture() throws {
        let folder = TemporaryFolder()
        defer { folder.remove() }
        let store = try Store(.file(folder.database))
        let id = try store.addLink(to: "back-squat", address: "https://youtu.be/a", title: "YouTube video")
        try store.keepPreview(
            LinkPreview(title: nil, image: Self.picture), of: id, at: "https://youtu.be/a", replacingTitle: "x")
        try FileManager.default.removeItem(at: Store.previewsFolder(of: folder.database))
        let link = try #require(try store.links(of: "back-squat").first)
        #expect(link.image == nil && link.previewFetched != nil)
    }

    /// A UI test's fresh start removes its pictures with its database.
    @Test func removingADatabaseRemovesItsPictures() throws {
        let folder = TemporaryFolder()
        defer { folder.remove() }
        let store = try Store(.file(folder.database))
        let id = try store.addLink(to: "back-squat", address: "https://youtu.be/a", title: "YouTube video")
        try store.keepPreview(
            LinkPreview(title: nil, image: Self.other), of: id, at: "https://youtu.be/a", replacingTitle: "x")
        try Store.remove(at: folder.database)
        #expect(!FileManager.default.fileExists(atPath: Store.previewsFolder(of: folder.database).path))
    }

    private func pictures(in folder: TemporaryFolder) throws -> [String] {
        let previews = Store.previewsFolder(of: folder.database)
        guard FileManager.default.fileExists(atPath: previews.path) else { return [] }
        return try FileManager.default.contentsOfDirectory(atPath: previews.path).sorted()
    }
}

extension Date {
    fileprivate static let fixture = Date(timeIntervalSince1970: 1_787_000_000)
}
