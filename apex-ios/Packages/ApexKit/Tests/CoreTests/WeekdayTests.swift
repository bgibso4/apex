import Core
import Testing

struct WeekdayTests {
    /// The design draws a week Monday to Sunday, and the order of the cases is what a screen lists a week in.
    @Test func theWeekRunsMondayToSunday() {
        #expect(Weekday.allCases.count == 7)
        #expect(Weekday.allCases.first == .monday)
        #expect(Weekday.allCases.last == .sunday)
        #expect(Weekday.allCases == Weekday.allCases.sorted())
    }
}
