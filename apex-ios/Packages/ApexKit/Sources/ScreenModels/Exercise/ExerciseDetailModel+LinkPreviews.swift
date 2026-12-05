import Core
import Foundation
import Training

/// Link previews (APEX README, "Link previews", owner 2026-11-21; Ben's pick A, 2026-12-04, a trial): the open
/// sheet's address is fetched once, half a second after it stops changing, through the `LinkPreviews` gateway.
/// Opening Resources or a link's Edit link fetches nothing. ✓ keeps the link at once; a fetch still out is followed,
/// and what it brings is kept when it lands (the row shows the address, then fades to the real title). A failure
/// shows no error: the row is today's.
extension ExerciseDetailModel {
    /// "About half a second after pasting or typing stops" (README).
    static let previewDelay = Duration.milliseconds(500)

    /// Add link's Title (the demo's preview row): what he typed, else, once the fetch is back, the page's title or
    /// the one made from the address; empty while it fetches, which shows "Title".
    public var addLinkTitle: String {
        if let titleBeingAdded { return titleBeingAdded }
        guard let sheetPreview, !sheetPreview.isFetching else { return "" }
        return sheetPreview.title ?? ResourceLink.title(of: sheetPreview.address)
    }

    /// Add link's Title, typed: his from then on, never overwritten by the page's. One line: a return keeps the link.
    /// A write of what it already shows (the field writes once more as it is left) is not typing.
    public func typeAddLinkTitle(_ text: String) {
        guard linkBeingAdded != nil else { return }
        let line = text.filter { !$0.isNewline }
        if line != addLinkTitle { titleBeingAdded = line }
        if line != text { addLink() }
    }

    /// A Resources row as drawn: while its fetch is out, its address with the site under it; with a title of its own
    /// (the page's, or his), the site under it; with the one made from its address, the address under it.
    public func row(_ link: ExerciseLink) -> LinkRow {
        let isFetching = fetchingLinks.contains(link.id)
        let ownTitle = link.title != ResourceLink.title(of: link.address)
        return LinkRow(
            title: isFetching && !ownTitle ? ResourceLink.source(of: link.address) : link.title,
            line: isFetching || ownTitle
                ? ResourceLink.siteName(of: link.address) : ResourceLink.source(of: link.address),
            image: link.image,
            isFetching: isFetching,
            showsPlay: link.image != nil && ResourceLink.isVideo(link.address)
        )
    }

    /// The open sheet's address changed (typed, pasted, or the sheet closed: nil). A new web address starts its
    /// fetch after the half second, and the one before it is let go; the same address again changes nothing.
    func sheetAddressChanged(_ typed: String?) {
        let address = typed.flatMap(ResourceLink.address)
        guard typed == nil || address != sheetFetch?.address else { return }
        sheetFetch?.task?.cancel()
        sheetFetch = nil
        sheetPreview = nil
        if typed == nil { titleBeingAdded = nil }
        guard let address, let url = URL(string: address) else { return }
        let task = Task { [previews, previewWait] in
            do {
                try await previewWait(Self.previewDelay)
                return try await previews.preview(of: url)
            } catch {
                Self.logger.debug("No preview: \(String(describing: error), privacy: .public)")
                return LinkPreview.nothing
            }
        }
        sheetFetch = SheetFetch(address: address, task: task)
        sheetPreview = SheetPreview(address: address, isFetching: true, title: nil, image: nil)
        Task { await show(task, of: address) }
    }

    /// Edit link opens on what the link already has: nothing is fetched until its address changes. The address is
    /// read as the sheet reads it: an imported link keeps the old app's, which may have no scheme.
    func openPreview(of link: ExerciseLink) {
        let address = ResourceLink.address(link.address) ?? link.address
        sheetFetch = SheetFetch(address: address, task: nil)
        sheetPreview = SheetPreview(address: address, isFetching: false, title: nil, image: link.image)
    }

    /// The sheet's fetch has landed: shown while the sheet still holds its address. Edit link's title follows the
    /// new page while he has typed none.
    private func show(_ task: Task<LinkPreview, Never>, of address: String) async {
        let preview = await task.value
        guard sheetFetch?.task == task else { return }
        let title = preview.title?.trimmingCharacters(in: .whitespacesAndNewlines)
        sheetPreview = SheetPreview(
            address: address, isFetching: false, title: title?.isEmpty == false ? title : nil, image: preview.image)
        if let draft = linkBeingEdited, !draft.titleTyped {
            linkBeingEdited?.takePageTitle(sheetPreview?.title ?? ResourceLink.title(of: address))
        }
    }

    /// ✓ kept the link `id` at `address`: the sheet's fetch is kept with it, now if it has landed, else when it
    /// does, while its title is still `madeTitle`. Edit link with its address unchanged has nothing to follow.
    func followPreview(of id: UUID, at address: String, madeTitle: String) {
        let fetch = sheetFetch
        sheetFetch = nil
        guard let task = fetch?.task, fetch?.address == address else { return }
        if let sheetPreview, sheetPreview.address == address, !sheetPreview.isFetching {
            keep(LinkPreview(title: sheetPreview.title, image: sheetPreview.image), of: id, at: address, madeTitle)
            return
        }
        fetchingLinks.insert(id)
        Task {
            let preview = await task.value
            fetchingLinks.remove(id)
            keep(preview, of: id, at: address, madeTitle)
        }
    }

    /// The preview is decoration: a write that fails leaves today's row, logged, never an alert.
    private func keep(_ preview: LinkPreview, of id: UUID, at address: String, _ madeTitle: String) {
        do {
            try storage.keepPreview(preview, of: id, at: address, replacingTitle: madeTitle)
            reload()
        } catch {
            Self.logger.error("A link's preview could not be kept: \(String(describing: error), privacy: .public)")
        }
    }
}

/// The fetch of the open sheet's address; no task for the address Edit link opened with.
struct SheetFetch {
    let address: String
    let task: Task<LinkPreview, Never>?
}

/// What the open sheet shows of its address's page: the spinner while it fetches, then its picture (the play mark
/// on a video's) or the link tile.
public struct SheetPreview: Equatable, Sendable {
    public let address: String
    public let isFetching: Bool
    /// The page's own title, if it gave one.
    public let title: String?
    public let image: Data?

    public var showsPlay: Bool { image != nil && ResourceLink.isVideo(address) }
}

/// A Resources row as drawn (`ExerciseDetailModel.row(_:)`).
public struct LinkRow: Equatable, Sendable {
    public let title: String
    /// The line under the title: the site, or the start of the address.
    public let line: String
    public let image: Data?
    /// The spinner in the tile.
    public let isFetching: Bool
    public let showsPlay: Bool

    public init(title: String, line: String, image: Data?, isFetching: Bool, showsPlay: Bool) {
        self.title = title
        self.line = line
        self.image = image
        self.isFetching = isFetching
        self.showsPlay = showsPlay
    }
}
