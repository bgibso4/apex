/// A helper line under one of the exercise form's switches: its words, and the library's value drawn brighter after
/// them ("As the library says · **Distance**", the exercise form page, 2026-12-23).
public struct ExerciseFormLine: Hashable, Sendable {
    public let text: String
    /// What the library says, after `text`; nil for a line that names none.
    public let value: String?

    public init(_ text: String, value: String? = nil) {
        self.text = text
        self.value = value
    }
}
