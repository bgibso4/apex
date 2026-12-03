import Core

extension Day {
    /// "Archived Jul 2": how an archived exercise says when it was archived, wherever it is named (the Archived
    /// screen's rows, New exercise's match, Exercise detail's bar).
    nonisolated var archivedLine: String { "Archived \(monthAndDay)" }
}
