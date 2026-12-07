/// A short sheet's own height (`SheetFrame`'s `.content`), and where it rests (`rest(half:)`): its header, its content and, while a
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

    /// Where the sheet rests, below the full height every sheet can be pulled to (Ben, 2026-12-07, with a recording
    /// of another app's sheet: it rests at the system's half height, its content running on past its foot, and
    /// pulls up to full). A sheet whose content fits in half rests at its own height, so no empty room shows under
    /// what it holds; while a field types it grows by the bar from there, past half if need be (issue 357).
    public func rest(half: Double) -> Rest {
        Self(header: header, content: content, keyboardBar: 0).height <= half ? .content(height) : .half
    }

    public enum Rest: Equatable, Sendable {
        /// The system's half height.
        case half
        /// This height, the sheet's own.
        case content(Double)
    }
}
