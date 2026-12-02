import Training

/// What New exercise's ✓ asks when the name is one already in the list (r10b; 19a for an archived one), in the
/// system's alert: Open or Unarchive, or Add anyway.
public struct ExerciseDuplicate: Hashable, Sendable {
    public let id: Exercise.ID
    public let isArchived: Bool
    public let title: String
    public let message: String
    /// The first button: "Open Bench Press", "Unarchive Pec Deck".
    public let keep: String

    init(_ match: ExerciseMatches.Match) {
        id = match.id
        isArchived = match.isArchived
        if let archivedOn = match.archivedOn {
            title = "\(match.name) is archived"
            message =
                "Archived \(archivedOn.monthAndDay). Bring it back with its history, or add a new \(match.name)."
            keep = "Unarchive \(match.name)"
        } else {
            title = "\(match.name) already exists"
            let logged = match.lastDay == nil ? "Not logged yet." : "Logged \(match.line)."
            message = "\(logged) Open it, or add a second \(match.name)."
            keep = "Open \(match.name)"
        }
    }
}
