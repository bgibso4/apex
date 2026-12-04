import Foundation

/// The rows Recent runs draws while it moves from one list to the next (Motion Explorations turn 7): the new list,
/// with each row that left it kept at its old place until it has gone, and what each row does.
/// - u3, a run kept: it opens at its place, and the row it pushes past four fades, then folds.
/// - u4, a run deleted: it slides out, its gap closes, and the run under the four comes up into the last place.
/// With no change, or one the lists do not show (a run kept older than the four), every row stays.
public nonisolated struct RecentRunsMotion: Equatable, Sendable {
    public enum Role: Equatable, Sendable {
        case staying
        /// The run just kept: opens at its place, fades in, tinted blue that fades after (u3).
        case arriving
        /// Pushed past four by the run kept: fades, then folds (u3).
        case pushedOut
        /// The run deleted: slides left as it fades, then its gap closes (u4).
        case deleted
        /// The run that comes up into the last place a deleted run left: opens and fades up (u4).
        case comingUp
    }

    public struct Item: Equatable, Sendable, Identifiable {
        public let row: RunRow
        public let role: Role
        public var id: UUID { row.id }
    }

    /// Top to bottom.
    public let items: [Item]

    /// From the rows shown, `old`, to those to show, `new`, after `change`.
    public init(from old: [RunRow], to new: [RunRow], change: RunChange?) {
        let oldIDs = Set(old.map(\.id))
        let newIDs = Set(new.map(\.id))
        let leaving: Role
        let joining: Role
        switch change {
        case .added(let id) where newIDs.contains(id) && !oldIDs.contains(id):
            (leaving, joining) = (.pushedOut, .staying)
        case .deleted(let id) where oldIDs.contains(id) && !newIDs.contains(id):
            (leaving, joining) = (.deleted, .comingUp)
        default:
            items = new.map { Item(row: $0, role: .staying) }
            return
        }
        var items = new.map { row in
            Item(row: row, role: oldIDs.contains(row.id) ? .staying : change == .added(row.id) ? .arriving : joining)
        }
        // A deleted run slides out from its own place; a run pushed past four folds away under the rest.
        for (index, row) in old.enumerated() where !newIDs.contains(row.id) {
            let place = leaving == .deleted ? min(index, items.count) : items.count
            items.insert(Item(row: row, role: leaving), at: place)
        }
        self.items = items
    }
}
