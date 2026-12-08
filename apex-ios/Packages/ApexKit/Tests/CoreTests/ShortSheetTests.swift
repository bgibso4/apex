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

    // Where a short sheet opens and rests (Ben, 2026-12-07, after the recordings: "I would preferably like to have
    // it tall enough, right from the beginning, to show all the content"): its own height, capped at full. The
    // simulator's full height is 778.
    private static let full = 778.0

    @Test func aSheetOpensAtItsOwnHeightSoAllItsContentShows() {
        let sheet = ShortSheet(header: Self.header, content: 440, keyboardBar: 0)
        #expect(sheet.rest(full: Self.full) == .content(501))
    }

    @Test func aSheetTallerThanFullOpensAtFull() {
        #expect(ShortSheet(header: Self.header, content: 900, keyboardBar: 0).rest(full: Self.full) == .full)
    }

    @Test func aSheetExactlyFullRestsAtItsContent() {
        #expect(ShortSheet(header: Self.header, content: 717, keyboardBar: 0).rest(full: Self.full) == .content(778))
    }

    /// Issue 357 kept: a sheet grows by the keyboard's bar while a field types.
    @Test func aSheetGrowsByTheBarWhileAFieldTypes() {
        let typing = ShortSheet(header: Self.header, content: 300, keyboardBar: Self.bar)
        #expect(typing.rest(full: Self.full) == .content(405))
    }

    /// The bar is left out of the choice: a sheet taller than full stays at full while a field types.
    @Test func aSheetTallerThanFullStaysAtFullWhileAFieldTypes() {
        #expect(ShortSheet(header: Self.header, content: 900, keyboardBar: Self.bar).rest(full: Self.full) == .full)
    }

    /// A sheet that fits grows by the bar past full while a field types: it keeps its own height and its content.
    @Test func aSheetThatFitsGrowsByTheBarEvenPastFull() {
        let typing = ShortSheet(header: Self.header, content: 700, keyboardBar: Self.bar)
        #expect(typing.rest(full: Self.full) == .content(805))
    }
}
