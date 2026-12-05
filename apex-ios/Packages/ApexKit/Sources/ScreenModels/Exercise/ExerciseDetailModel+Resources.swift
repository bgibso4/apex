import Foundation
import Training

extension ExerciseDetailModel {
    /// Add link's ✓ (the README's short sheet, opened by the card's last row): blue once what is typed is a web
    /// address.
    public var canAddLink: Bool { linkBeingAdded.flatMap(ResourceLink.address) != nil }

    /// Add link tapped: the sheet opens, its field empty.
    public func openAddLink() { linkBeingAdded = "" }

    /// ✓: keeps the link with the title he typed, else the one made from its address, and the sheet closes. Its
    /// preview is kept with it, now or when the fetch lands (`followPreview`), the page's title only in place of the
    /// made one.
    public func addLink() {
        guard let typed = linkBeingAdded, let address = ResourceLink.address(typed) else { return }
        let made = ResourceLink.title(of: address)
        let title = titleBeingAdded.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.flatMap {
            $0.isEmpty ? nil : $0
        }
        var id: UUID?
        write("Add link") { id = try storage.addLink(to: exercise.id, address: address, title: title ?? made) }
        guard writeFailure == nil, let id else { return }
        followPreview(of: id, at: address, madeTitle: made)
        linkBeingAdded = nil
    }

    /// The field's text: taken only while the sheet is open. A field writes once more as it leaves; taken after ✓ or
    /// the sheet's close, that late change opened the sheet again (`LiveWorkoutModel.changeNote`).
    public func typeLink(_ text: String) {
        guard linkBeingAdded != nil else { return }
        linkBeingAdded = text
    }

    /// The sheet's Paste (issue 357): what was copied goes into the open sheet's address field, trimmed (an app's
    /// Copy link can end in a newline). A link copied as a web address alone (Safari's Copy Link) arrives as its
    /// text too (`PasteButton`, held by `ExercisesJourneyTests`). Text that is no web address still goes in, so he
    /// can fix it; ✓ stays grey until he does. Taken only while a sheet is open.
    public func pasteLink(_ text: String) {
        let pasted = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if linkBeingAdded != nil {
            typeLink(pasted)
        } else {
            linkBeingEdited?.address = pasted
        }
    }

    /// Press and hold › Edit link: its address and title in the link sheet, as they are.
    public func openEdit(_ link: ExerciseLink) {
        openPreview(of: link)
        linkBeingEdited = LinkDraft(link: link, title: link.title, address: link.address)
    }

    /// Edit link's ✓ is greyed while its address is no web address.
    public var canSaveLink: Bool { linkBeingEdited.flatMap { ResourceLink.address($0.address) } != nil }

    /// Edit link's ✓: a title of only spaces is made from the address again. Another address whose fetch is still
    /// out takes the title made from it while he typed none here, so the new page's lands in its place (NEEDS BEN:
    /// Edit link with a new address fetches again). The sheet closes once it is kept; a write that fails leaves it
    /// open with what was typed.
    public func saveLink() {
        guard let draft = linkBeingEdited, let address = ResourceLink.address(draft.address) else { return }
        let made = ResourceLink.title(of: address)
        let typed = draft.title.trimmingCharacters(in: .whitespacesAndNewlines)
        let awaitsPage = address != draft.link.address && !draft.titleTyped && sheetPreview?.isFetching == true
        write("Edit link") {
            try storage.editLink(draft.link.id, address: address, title: typed.isEmpty || awaitsPage ? made : typed)
        }
        guard writeFailure == nil else { return }
        followPreview(of: draft.link.id, at: address, madeTitle: made)
        linkBeingEdited = nil
    }

    /// Edit link's Title, typed: it wraps on two lines but is one line, so a return typed in it keeps the edit, as
    /// the keyboard's Done would. Taken only while the sheet is open (`typeLink`).
    public func typeLinkTitle(_ text: String) {
        guard linkBeingEdited != nil else { return }
        let line = text.filter { !$0.isNewline }
        linkBeingEdited?.title = line
        if line != text { saveLink() }
    }

    /// Press and hold › Remove: gone at once, with Undo offered (exercise-detail-notes: "Remove shows an Undo
    /// toast").
    public func remove(_ link: ExerciseLink) {
        write("Remove link") { try storage.removeLink(link.id) }
        if writeFailure == nil { removedLink = link }
    }

    /// The toast's Undo: the link back in its place.
    public func undoRemove() {
        guard let link = removedLink else { return }
        removedLink = nil
        write("Undo") { try storage.restoreLink(link) }
    }

    /// The toast went: nothing to undo any more.
    public func forgetRemoved() { removedLink = nil }

    /// Edit link or Remove picked: the one-time line under the card goes for good (a default: the menu's opening
    /// cannot be seen). A write that fails leaves the line, logged: it is a hint, not his data.
    public func linkMenuUsed() {
        guard showsLinkHint else { return }
        showsLinkHint = false
        do {
            try storage.seeLinkHint()
        } catch {
            Self.logger.error(
                "The links' hint could not be kept as seen: \(String(describing: error), privacy: .public)")
        }
    }
}

/// A link in Edit link's sheet, as it is being changed.
public struct LinkDraft: Equatable, Sendable {
    public let link: ExerciseLink
    /// Its Title: once he changes it, his, and the new page's title never replaces it. A write of the same text (the
    /// field writes once more as it is left) changes nothing.
    public var title: String { didSet { if title != oldValue { titleTyped = true } } }
    public var address: String
    private(set) var titleTyped = false

    /// The new page's title, in place of one he has not typed.
    mutating func takePageTitle(_ title: String) {
        self.title = title
        titleTyped = false
    }
}
