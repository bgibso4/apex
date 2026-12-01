/// How long a press goes on showing once the finger has lifted. A tap on a card inside a scroll view is pressed for
/// a few milliseconds, too short to see, so a press shows for a least time, counted from when it began; one held
/// that long lets go at once. What the tap does never waits for it.
/// Decided by Ben on 2026-11-30 (design/README.md): "a click of it is too quick ... I don't want to slow things down."
package enum PressHold {
    /// - Parameters:
    ///   - pressedFor: how long the press had shown when the finger lifted.
    ///   - minimum: the least time a press shows.
    package static func remaining(pressedFor: Duration, minimum: Duration) -> Duration {
        max(minimum - pressedFor, .zero)
    }
}
