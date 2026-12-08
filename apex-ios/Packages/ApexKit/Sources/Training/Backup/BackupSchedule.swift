/// When a copy is made by itself (Ben, 2026-12-07: "i want this backup to work automatically though"): when a
/// workout is finished, and when the app goes to the background after something changed since the last copy.
/// Nothing is his to press.
///
/// Changes are counted, not flagged: a copy clears only the changes made before it began, so one made while it
/// was being written is left for the next.
public nonisolated struct BackupSchedule: Sendable {
    public enum Event: Sendable {
        case workoutFinished
        case wentToBackground
    }

    /// A copy to make, holding the changes it covers.
    public struct Copy: Equatable, Sendable {
        fileprivate let changes: Int
    }

    private var changes = 0
    private var copiedChanges = 0

    public init() {}

    /// Storage was written to.
    public mutating func changed() {
        changes += 1
    }

    /// The copy `event` asks for, or nil when nothing changed since the last copy.
    public func copies(on event: Event) -> Copy? {
        switch event {
        case .workoutFinished: copy()
        case .wentToBackground: changes == copiedChanges ? nil : copy()
        }
    }

    /// A copy whatever changed: a finished workout's, or one asked for.
    public func copy() -> Copy {
        Copy(changes: changes)
    }

    /// `copy` was made: the changes it covers are in a copy. A copy that failed is never told, so its changes stay.
    public mutating func copied(_ copy: Copy) {
        copiedChanges = max(copiedChanges, copy.changes)
    }
}
