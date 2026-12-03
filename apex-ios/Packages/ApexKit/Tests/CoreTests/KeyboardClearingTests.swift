import Core
import Testing

struct KeyboardClearingTests {
    private static let barTop = 498.0

    /// `scrolls` asked outside `#expect`, which cannot call a mutating method.
    private func scrolls(_ clearing: inout KeyboardClearing, fieldBottom: Double, visibleBottom: Double) -> Bool {
        clearing.scrolls(fieldBottom: fieldBottom, visibleBottom: visibleBottom)
    }

    @Test func aFieldItsGapAboveTheBarStaysWhereItIs() {
        var clearing = KeyboardClearing(gap: 24)
        #expect(!scrolls(&clearing, fieldBottom: 474, visibleBottom: Self.barTop))
        #expect(!scrolls(&clearing, fieldBottom: 300, visibleBottom: Self.barTop))
        #expect(!scrolls(&clearing, fieldBottom: 474 + KeyboardClearing.tolerance, visibleBottom: Self.barTop))
    }

    @Test func aFieldCloserThanItsGapOrUnderTheBarScrolls() {
        var clearing = KeyboardClearing(gap: 24)
        #expect(scrolls(&clearing, fieldBottom: 504, visibleBottom: Self.barTop))

        var closer = KeyboardClearing(gap: 24)
        #expect(scrolls(&closer, fieldBottom: 475, visibleBottom: Self.barTop))
    }

    @Test func noSecondScrollSetsOffWhileOneRuns() {
        var clearing = KeyboardClearing(gap: 24)
        #expect(scrolls(&clearing, fieldBottom: 640, visibleBottom: Self.barTop))
        #expect(!scrolls(&clearing, fieldBottom: 600, visibleBottom: Self.barTop))
        #expect(!scrolls(&clearing, fieldBottom: 520, visibleBottom: Self.barTop))
    }

    /// Ben's phone, 2026-12-03: a scroll set off while the visible area was still settling left the note under the
    /// bar, and nothing looked again.
    @Test func aScrollThatEndsShortOfTheGapIsFollowedByAnother() {
        var clearing = KeyboardClearing(gap: 24)
        #expect(scrolls(&clearing, fieldBottom: 640, visibleBottom: 532))
        clearing.scrollEnded(in: clearing.round)
        #expect(scrolls(&clearing, fieldBottom: 504, visibleBottom: Self.barTop))
    }

    @Test func aFieldAScrollCouldNotMoveIsNotScrolledAgain() {
        var clearing = KeyboardClearing(gap: 24)
        #expect(scrolls(&clearing, fieldBottom: 504, visibleBottom: Self.barTop))
        clearing.scrollEnded(in: clearing.round)
        #expect(!scrolls(&clearing, fieldBottom: 504, visibleBottom: Self.barTop))
    }

    @Test func aFieldAScrollCouldNotMoveIsScrolledAgainOnceTheVisibleBottomMoves() {
        var clearing = KeyboardClearing(gap: 24)
        #expect(scrolls(&clearing, fieldBottom: 640, visibleBottom: 600))
        clearing.scrollEnded(in: clearing.round)
        #expect(!scrolls(&clearing, fieldBottom: 640, visibleBottom: 600))
        #expect(scrolls(&clearing, fieldBottom: 640, visibleBottom: Self.barTop))
    }

    /// Ben's phone, 2026-12-03: a note that grows line by line as he types sank under the bar.
    @Test func aFieldThatGrowsUnderTheBarScrollsAgain() {
        var clearing = KeyboardClearing(gap: 24)
        #expect(scrolls(&clearing, fieldBottom: 640, visibleBottom: Self.barTop))
        clearing.scrollEnded(in: clearing.round)
        #expect(!scrolls(&clearing, fieldBottom: 474, visibleBottom: Self.barTop))
        #expect(scrolls(&clearing, fieldBottom: 497, visibleBottom: Self.barTop))
    }

    @Test func anotherFieldOrAnotherKeyboardStartsAfresh() {
        var clearing = KeyboardClearing(gap: 24)
        #expect(scrolls(&clearing, fieldBottom: 504, visibleBottom: Self.barTop))
        clearing.scrollEnded(in: clearing.round)
        clearing.reset()
        #expect(scrolls(&clearing, fieldBottom: 504, visibleBottom: Self.barTop))
    }

    /// A scroll for the field just left ends after the next field's has set off: it must not end that one too.
    @Test func aScrollFromBeforeAnotherFieldEndsNothing() {
        var clearing = KeyboardClearing(gap: 24)
        #expect(scrolls(&clearing, fieldBottom: 640, visibleBottom: Self.barTop))
        let first = clearing.round
        clearing.reset()
        #expect(scrolls(&clearing, fieldBottom: 700, visibleBottom: Self.barTop))
        let staleEnded = clearing.scrollEnded(in: first)
        #expect(!staleEnded)
        #expect(!scrolls(&clearing, fieldBottom: 650, visibleBottom: Self.barTop))
        let currentEnded = clearing.scrollEnded(in: clearing.round)
        #expect(currentEnded)
        #expect(scrolls(&clearing, fieldBottom: 650, visibleBottom: Self.barTop))
    }
}
