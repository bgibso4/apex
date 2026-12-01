import Core
import Testing

struct BarGroupsTests {
    private typealias Span = BarGroups.Span

    /// A row 330 wide with a 3 gap between bars and a 10 gap between groups: eleven bars are 26 wide each.
    private static func row(_ counts: [Int], width: Double = 330) -> BarGroups {
        BarGroups(counts: counts, width: width, barGap: 3, groupGap: 10)
    }

    @Test func everyBarIsOneWidth() {
        let row = Self.row([5, 5, 1])

        #expect(row.bars.map(\.width) == Array(repeating: 26, count: 11))
        #expect(row.bars.map(\.leading) == [0, 29, 58, 87, 116, 152, 181, 210, 239, 268, 304])
    }

    @Test func aGroupIsExactlyAsWideAsItsBars() {
        #expect(
            Self.row([5, 5, 1]).groups == [
                Span(leading: 0, width: 142), Span(leading: 152, width: 142), Span(leading: 304, width: 26),
            ])
    }

    /// The form of each name that is drawn, by its place among the widths given for its group: here 0 is the full
    /// name and 1 its short form. Pillars is Hypertrophy 5, Strength 5, Realization 1; a bar is 26 wide.
    @Test func aNameThatFitsInItsGroupIsDrawnInFull() {
        #expect(Self.row([5, 5, 1]).names(widths: [[95, 30], [62, 28], [20, 18]]) == [0, 0, 0])
    }

    @Test func aNameWiderThanItsGroupIsDrawnInItsShortForm() {
        #expect(Self.row([5, 5, 1]).names(widths: [[95, 30], [62, 28], [85, 24]]) == [0, 0, 1])
    }

    /// Twenty weeks: a bar is 12.25 wide, so the groups are 88.5, 88.5, 73.25, 27.5 and 12.25.
    @Test func aNameWhoseShortFormDoesNotFitEitherIsNotDrawn() {
        let names = Self.row([6, 6, 5, 2, 1]).names(widths: [[36], [95, 30], [62, 28], [34, 30], [32, 24]])

        #expect(names == [0, 1, 0, nil, nil])
    }

    @Test func aNameWithNoShortFormIsDrawnInFullOrNotAtAll() {
        #expect(Self.row([5, 5, 1]).names(widths: [[95], [62], [85]]) == [0, 0, nil])
    }

    @Test func aShortGroupInTheMiddleTakesItsShortFormAndItsNeighboursKeepTheirNames() {
        #expect(Self.row([5, 1, 5]).names(widths: [[95, 30], [85, 24], [62, 28]]) == [0, 1, 0])
    }

    @Test func twoShortGroupsSideBySideEachTakeTheirOwnShortForm() {
        #expect(Self.row([9, 1, 1]).names(widths: [[95, 30], [50, 22], [85, 24]]) == [0, 1, 1])
    }

    /// The room is the group's own width: neither the gap after it nor the bars of the next group count.
    @Test func aNameExactlyAsWideAsItsGroupFitsAndAHairWiderDoesNot() {
        #expect(Self.row([5, 5, 1]).names(widths: [[142], [142.5], [26.5, 26]]) == [0, nil, 1])
    }

    @Test func aGroupGivenNoNameHasNone() {
        #expect(Self.row([5, 5, 1]).names(widths: [[], [62], []]) == [nil, 0, nil])
    }

    @Test func nothingToPlace() {
        #expect(Self.row([]).bars.isEmpty)
        #expect(Self.row([]).groups.isEmpty)
        #expect(Self.row([]).names(widths: []).isEmpty)
    }

    @Test(arguments: [0.0, 5, -20])
    func aRowWithNoRoomForItsGapsHasBarsOfNoWidth(width: Double) {
        #expect(Self.row([2, 2], width: width).bars.map(\.width) == [0, 0, 0, 0])
    }
}
