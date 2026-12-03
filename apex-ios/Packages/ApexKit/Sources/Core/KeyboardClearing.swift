/// When the field being typed in is scrolled up clear of the keyboard's bar: whenever it sits closer than `gap` above
/// the bottom of what its scroll view shows, which with the keyboard up is the bar's top. Asked each time the field
/// or that bottom moves, and again when a scroll ends: one scroll at a time, a scroll that ends short is followed by
/// another, and a field a scroll could not move (the content's end) is left where it is until it or that bottom
/// moves.
/// Design: APEX README, "Forms and editing" › Keyboard: "the tapped field sits above it with at least 24pt clear".
/// Ben's phone, 2026-12-03: a note left under the bar by a scroll set off while the keyboard was still arriving, and
/// a note that grew under it as he typed.
public struct KeyboardClearing: Sendable {
    /// A field this near its place is in it: positions are reported to a fraction of a pixel.
    public static let tolerance = 0.5

    /// How far above the bar the field's bottom is kept.
    public let gap: Double
    private var scrolling = false
    /// Counts fresh starts: a scroll's end counts only in the round it was set off in.
    public private(set) var round = 0
    /// Where the field's bottom and the visible bottom were when the last scroll set off, while the field is still
    /// not clear.
    private var triedFrom: (fieldBottom: Double, visibleBottom: Double)?

    public init(gap: Double) {
        self.gap = gap
    }

    /// Whether to scroll the field up now. A yes starts a scroll: call `scrollEnded(in:)` with `round`, as it was
    /// then, when it ends.
    public mutating func scrolls(fieldBottom: Double, visibleBottom: Double) -> Bool {
        guard !scrolling else { return false }
        guard fieldBottom + gap - visibleBottom > Self.tolerance else {
            triedFrom = nil
            return false
        }
        if let triedFrom, abs(triedFrom.fieldBottom - fieldBottom) <= Self.tolerance,
            abs(triedFrom.visibleBottom - visibleBottom) <= Self.tolerance
        {
            return false
        }
        scrolling = true
        triedFrom = (fieldBottom, visibleBottom)
        return true
    }

    /// A scroll set off in `round` has ended. Whether it counted: one from before another field or another keyboard
    /// does not, and nothing follows it.
    @discardableResult
    public mutating func scrollEnded(in round: Int) -> Bool {
        guard round == self.round else { return false }
        scrolling = false
        return true
    }

    /// Another field, or the keyboard gone: nothing tried yet, and no scroll waited for.
    public mutating func reset() {
        scrolling = false
        triedFrom = nil
        round += 1
    }
}
