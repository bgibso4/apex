/// Whether a card shows its press, and since when. A press is shown when iOS says the card is pressed, and, where
/// the card asks for it, as soon as a finger lands on it: inside a scroll view iOS says a quick tap is pressed only
/// as the finger lifts (measured on the simulator, 2026-11-30: 30 to 90 ms after the finger landed, in the same
/// millisecond as the release). It lets go once neither holds it and the least time is up (`PressHold`).
public struct PressShowing: Equatable, Sendable {
    /// When the press began to show; nil while the card is at rest.
    public private(set) var since: ContinuousClock.Instant?
    /// A finger is on the card, as the card's own touch probe saw it.
    private var touching = false
    /// iOS says the card is pressed.
    private var pressed = false
    /// This showing began with a finger landing, so iOS's press that follows belongs to it.
    private var landed = false

    public init() {}

    public var isShown: Bool { since != nil }

    /// A finger landed on the card: a new press, shown at once.
    public mutating func fingerLanded(at now: ContinuousClock.Instant) {
        touching = true
        landed = true
        since = now
    }

    /// The finger lifted: the press may now let go.
    public mutating func fingerLifted() {
        touching = false
    }

    /// The finger moved off as a scroll does, or the touch was taken away. A press iOS has not confirmed goes at
    /// once: the list is moving, not being tapped.
    public mutating func fingerLeft() {
        touching = false
        if !pressed { rest() }
    }

    /// iOS says the card is pressed, or no longer is. A press that began with a finger landing keeps its start;
    /// any other starts now, as one that follows a press still letting go does.
    public mutating func system(pressed: Bool, at now: ContinuousClock.Instant) {
        self.pressed = pressed
        if pressed, !landed || since == nil { since = now }
    }

    /// How long until the press lets go: nil while a finger or iOS still holds it, or when nothing shows.
    public func remaining(at now: ContinuousClock.Instant, minimum: Duration) -> Duration? {
        guard let since, !touching, !pressed else { return nil }
        return PressHold.remaining(pressedFor: now - since, minimum: minimum)
    }

    /// The least time is up: back to rest, unless the card was pressed again meanwhile.
    public mutating func letGo() {
        guard !touching, !pressed else { return }
        rest()
    }

    private mutating func rest() {
        since = nil
        landed = false
    }
}
