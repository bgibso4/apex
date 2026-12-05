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
}
