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

    @Test func theDaysUntilAWeekdayAreCountedForward() {
        #expect(Weekday.monday.days(until: .monday) == 0)
        #expect(Weekday.monday.days(until: .wednesday) == 2)
        #expect(Weekday.wednesday.days(until: .monday) == 5)
        #expect(Weekday.sunday.days(until: .saturday) == 6)
    }
}
