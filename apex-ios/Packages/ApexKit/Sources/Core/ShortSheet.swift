/// The height of a sheet as tall as its content (`SheetFrame`'s `.content`): its header, its content and, while a
/// field in it types, the keyboard's bar, which is inset at the foot of the sheet's scroll view. Counting the bar
/// keeps the content's whole height in the scrolling area, so a field already 24 pt above the content's end is never
/// scrolled up to clear the bar (issue 357: Add link's field went under the header on Ben's phone).
/// Design: APEX README, "Forms and editing" › Keyboard: "a sheet's scrolling area ends at the top of the keyboard's
/// bar, so the tapped field sits above it with at least 24pt clear".
public struct ShortSheet: Equatable, Sendable {
    public let header: Double
    public let content: Double
    /// The keyboard's bar's height while a field types, 0 otherwise.
    public let keyboardBar: Double

    public init(header: Double, content: Double, keyboardBar: Double) {
        self.header = header
        self.content = content
        self.keyboardBar = keyboardBar
    }

    /// Rounded up: a fraction of a point short would let a sheet at rest scroll by it.
    public var height: Double { (header + content + keyboardBar).rounded(.up) }
}
