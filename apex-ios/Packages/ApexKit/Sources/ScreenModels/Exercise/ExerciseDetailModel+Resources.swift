import Foundation
import Training

extension ExerciseDetailModel {
    /// Add link (the demo's: the last row of the card opens a field in place, with Paste and ✓): the address being
    /// typed, while the field is open; nil shows the Add link row.
    public var canAddLink: Bool { linkBeingAdded.flatMap(ResourceLink.address) != nil }

    /// Add link tapped: the field opens in place, empty.
    public func openAddLink() { linkBeingAdded = "" }

    /// ✓: keeps the link with its title made from the address (nothing is fetched yet), and the field closes.
    public func addLink() {
        guard let typed = linkBeingAdded, let address = ResourceLink.address(typed) else { return }
        write("Add link") {
            try storage.addLink(to: exercise.id, address: address, title: ResourceLink.title(of: address))
        }
        if writeFailure == nil { linkBeingAdded = nil }
    }

    /// The field left with nothing kept.
    public func cancelAddLink() { linkBeingAdded = nil }

    /// The field's text: taken only while it is open. A field writes once more as it leaves; taken after ✓ or its
    /// close, that late change opened the field again (`LiveWorkoutModel.changeNote`).
    public func typeLink(_ text: String) {
        guard linkBeingAdded != nil else { return }
        linkBeingAdded = text
    }

    /// Press and hold › Edit link: its title and address in the system's alert, as they are.
    public func openEdit(_ link: ExerciseLink) {
        linkBeingEdited = LinkDraft(link: link, title: link.title, address: link.address)
    }

    /// Edit link's Save is greyed while its address is no web address.
    public var canSaveLink: Bool { linkBeingEdited.flatMap { ResourceLink.address($0.address) } != nil }

    /// The alert's Save: a title of only spaces is made from the address again.
    public func saveLink() {
        guard let draft = linkBeingEdited, let address = ResourceLink.address(draft.address) else { return }
        linkBeingEdited = nil
        let title = draft.title.trimmingCharacters(in: .whitespacesAndNewlines)
        write("Edit link") {
            try storage.editLink(
                draft.link.id, address: address, title: title.isEmpty ? ResourceLink.title(of: address) : title)
        }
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

/// A link in Edit link's alert, as it is being changed.
public struct LinkDraft: Equatable, Sendable {
    public let link: ExerciseLink
    public var title: String
    public var address: String
}
