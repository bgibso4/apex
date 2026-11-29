import Core
import Testing

struct WeekdayTests {
    @Test func aWeekThatOpensOnSundayRunsSundayToSaturday() {
        #expect(
            Weekday.sunday.week == [.sunday, .monday, .tuesday, .wednesday, .thursday, .friday, .saturday])
    }

    @Test func aWeekThatOpensOnMondayRunsMondayToSunday() {
        #expect(
            Weekday.monday.week == [.monday, .tuesday, .wednesday, .thursday, .friday, .saturday, .sunday])
    }

    @Test(arguments: Weekday.allCases)
    func aWeekHasEveryDayOnceAndOpensOnItsFirst(first: Weekday) {
        #expect(first.week.first == first)
        #expect(first.week.count == 7)
        #expect(Set(first.week).count == 7)
    }
}
