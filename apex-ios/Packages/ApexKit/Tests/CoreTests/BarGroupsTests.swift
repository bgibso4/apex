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

    @Test func aNameNeverChangesAWidth() {
        let row = Self.row([5, 5, 1])
        let bars = row.bars

        _ = row.names(widths: [95, 62, 85])

        #expect(row.bars == bars)
        #expect(row.groups.last?.width == 26)
    }

    @Test func aNameThatFitsStartsUnderItsGroupsFirstBar() {
        #expect(
            Self.row([5, 5, 1]).names(widths: [95, 62, 20]) == [
                Span(leading: 0, width: 95), Span(leading: 152, width: 62), Span(leading: 304, width: 20),
            ])
    }

    /// Pillars: Hypertrophy 5, Strength 5, Realization 1.
    @Test func theNameOfAOneBarLastGroupEndsAtTheRowsEnd() {
        #expect(
            Self.row([5, 5, 1]).names(widths: [95, 62, 85]) == [
                Span(leading: 0, width: 95), Span(leading: 152, width: 62), Span(leading: 245, width: 85),
            ])
    }

    @Test func theNameOfAOneBarMiddleGroupEndsWhereItsGroupDoesAndTheNameBeforeItIsCut() {
        #expect(
            Self.row([5, 1, 5]).names(widths: [95, 85, 62]) == [
                Span(leading: 0, width: 83), Span(leading: 93, width: 85), Span(leading: 188, width: 62),
            ])
    }

    @Test func twoShortGroupsSideBySideKeepTheirNamesWholeAndInOrder() {
        #expect(
            Self.row([9, 1, 1]).names(widths: [95, 50, 85]) == [
                Span(leading: 0, width: 95), Span(leading: 185, width: 50), Span(leading: 245, width: 85),
            ])
    }

    @Test func aNameWithNoRoomIsCutToTheRoomBeforeTheNext() {
        #expect(
            Self.row([1, 1], width: 60).names(widths: [40, 40]) == [
                Span(leading: 0, width: 10), Span(leading: 20, width: 40),
            ])
    }

    @Test func aNameWiderThanTheRowTakesTheRowAndLeavesNoneBeforeIt() {
        #expect(
            Self.row([1, 1], width: 60).names(widths: [40, 80]) == [
                Span(leading: 0, width: 0), Span(leading: 0, width: 60),
            ])
    }

    @Test func namesNeverOverlapOrLeaveTheRow() {
        let row = Self.row([1, 1, 1, 8])
        let names = row.names(widths: [70, 90, 60, 110])

        // To a hair: a name cut to its room ends where the room does, give or take the last bit of a sum.
        let hair = 0.000_001
        #expect(names.allSatisfy { $0.leading >= 0 && $0.leading + $0.width <= 330 + hair })
        for (name, next) in zip(names, names.dropFirst()) {
            #expect(name.leading + name.width <= next.leading - 10 + hair || name.width == 0)
        }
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
