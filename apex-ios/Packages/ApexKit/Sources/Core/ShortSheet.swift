/// A short sheet's own height (`SheetFrame`'s `.content`), and where it rests (`rest(full:)`). Its height is its
/// header, its content and, while a field in it types, the keyboard's bar, inset at the foot of its scroll view. The
/// bar counted keeps the content's whole height in the scrolling area, so a field already 24 pt above the content's end
/// is never scrolled up to clear the bar (issue 357: Add link's field went under the header on Ben's phone).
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

    /// Where the sheet opens and rests, below the full height every sheet can be pulled to: its own height, so all
    /// it holds shows from the start, or full when it holds more (Ben, 2026-12-07, after the recordings: "I would
    /// preferably like to have it tall enough, right from the beginning, to show all the content"). While a field
    /// types it grows by the bar from there (issue 357); the bar does not decide between the two.
    public func rest(full: Double) -> Rest {
        Self(header: header, content: content, keyboardBar: 0).height <= full ? .content(height) : .full
    }

    public enum Rest: Equatable, Sendable {
        /// The system's full height.
        case full
        /// This height, the sheet's own.
        case content(Double)
    }
}
