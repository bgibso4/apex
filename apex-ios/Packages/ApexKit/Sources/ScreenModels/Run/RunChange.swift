import Foundation

/// What the Run tab's last write did to its runs, so Recent runs can move as the design does (Motion Explorations
/// turn 7, u3 and u4). An edit, or a read after storage changed elsewhere, is no change: the rows are just shown.
public nonisolated enum RunChange: Equatable, Sendable {
    /// A new run was kept (u3).
    case added(UUID)
    /// A run was deleted (u4).
    case deleted(UUID)
}
