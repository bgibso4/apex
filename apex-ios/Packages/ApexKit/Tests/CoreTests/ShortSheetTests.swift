import Core
import Testing

/// Issue 357 (Ben's phone, 2026-12-04): Add link's short sheet, its field typing, with the keyboard's bar inset at
/// the foot of its scroll view. Its numbers: a header of 61 (the grabber's 17 and the title row's 44), content of 84
/// (12 above the 48-pt field, 24 under it) and the bar's 44.
struct ShortSheetTests {
    private static let header = 61.0
    private static let content = 84.0
    private static let bar = 44.0
    /// The field's bottom in the content: 12 above it, its 48.
    private static let fieldBottom = 60.0

    @Test func aSheetIsItsHeaderAndContentWithNoBar() {
        #expect(ShortSheet(header: Self.header, content: Self.content, keyboardBar: 0).height == 145)
    }

    @Test func whileAFieldTypesTheSheetGrowsByTheBar() {
        #expect(ShortSheet(header: Self.header, content: Self.content, keyboardBar: Self.bar).height == 189)
    }

    @Test func aFractionOfAPointIsRoundedUpSoASheetAtRestNeverScrolls() {
        #expect(ShortSheet(header: 61.2, content: 84.1, keyboardBar: 0).height == 146)
    }

    /// The bug: with the bar taking its room from the content, the field sat closer than 24 to the bar and was
    /// scrolled up under the header. With the sheet grown by it, the field is already clear and stays.
    @Test func theBarTakesNoneOfTheContentsRoomSoTheFieldIsNotScrolled() {
        let sheet = ShortSheet(header: Self.header, content: Self.content, keyboardBar: Self.bar)
        // What the scroll view shows between the header and the bar.
        let scrollingArea = sheet.height - Self.header - Self.bar
        #expect(scrollingArea == Self.content)
        // `scrolls` is asked outside `#expect`, which cannot call a mutating method.
        var clearing = KeyboardClearing(gap: 24)
        let scrollsNow = clearing.scrolls(fieldBottom: Self.fieldBottom, visibleBottom: scrollingArea)
        #expect(!scrollsNow)

        // As it was: the sheet its header and content alone, the bar's 44 taken from the scrolling area.
        var then = KeyboardClearing(gap: 24)
        let scrolledThen = then.scrolls(fieldBottom: Self.fieldBottom, visibleBottom: Self.content - Self.bar)
        #expect(scrolledThen)
    }

    // Where a short sheet rests (Ben, 2026-12-07: "it fully goes below the screen"; his recording of another app's
    // sheet resting at the system's half height with its content running on past its foot). The run detail sheet:
    // header 61, content 440; the simulator's half 389.
    private static let half = 389.0

    @Test func aSheetTallerThanHalfRestsAtHalfWithItsContentRunningOnPastItsFoot() {
        #expect(ShortSheet(header: Self.header, content: 440, keyboardBar: 0).rest(half: Self.half) == .half)
    }

    @Test func aSheetThatFitsInHalfRestsAtItsContentSoNoEmptyRoomShowsUnderIt() {
        #expect(
            ShortSheet(header: Self.header, content: Self.content, keyboardBar: 0).rest(half: Self.half)
                == .content(145))
    }

    @Test func aSheetExactlyHalfRestsAtItsContent() {
        #expect(ShortSheet(header: Self.header, content: 328, keyboardBar: 0).rest(half: Self.half) == .content(389))
    }

    /// Issue 357 kept: a sheet that fits grows by the keyboard's bar while a field types, even past half, so the bar
    /// takes none of the content's room; it does not drop to half and scroll the field.
    @Test func aSheetThatFitsGrowsByTheBarEvenPastHalf() {
        let typing = ShortSheet(header: Self.header, content: 300, keyboardBar: Self.bar)
        #expect(typing.rest(half: Self.half) == .content(405))
    }

    /// The bar is left out of the choice: a sheet taller than half stays at half while a field types.
    @Test func aSheetTallerThanHalfStaysAtHalfWhileAFieldTypes() {
        #expect(ShortSheet(header: Self.header, content: 440, keyboardBar: Self.bar).rest(half: Self.half) == .half)
    }
}
