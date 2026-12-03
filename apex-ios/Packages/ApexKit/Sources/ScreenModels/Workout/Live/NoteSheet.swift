import Training

/// A card's Note sheet: the draft of one exercise's note, the screen's until ✓ keeps it. Design: the live demo's
/// Note sheet, `openNote` and `saveNote` (design/export/app/live.dc.html).
public struct NoteSheet: Equatable, Sendable {
    /// The chips under the field, each adding its words to the draft.
    public static let chips = ["felt heavy", "machine busy", "form cue"]

    public let exerciseID: Exercise.ID
    /// "Note for Barbell Row".
    public let placeholder: String
    public var draft: String

    init(_ exercise: Exercise, note: String?) {
        exerciseID = exercise.id
        placeholder = "Note for \(exercise.name)"
        draft = note ?? ""
    }

    /// A chip's words, after ", " when the draft has text.
    public mutating func add(_ chip: String) {
        draft = draft.allSatisfy(\.isWhitespace) ? chip : draft + ", " + chip
    }

    /// What ✓ keeps: the draft trimmed.
    var kept: String { draft.trimmingCharacters(in: .whitespacesAndNewlines) }
}
