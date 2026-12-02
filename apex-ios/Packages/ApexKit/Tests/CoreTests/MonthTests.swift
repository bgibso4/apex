import Core
import Testing

struct MonthTests {
    private func day(_ iso: String) -> Day {
        guard let day = Day(iso: iso) else { fatalError("Not a day: \(iso)") }
        return day
    }

    @Test func aMonthStartsOnItsFirstDay() {
        #expect(Month(containing: day("2026-08-20")).first == day("2026-08-01"))
    }

    @Test func monthsAreCountedAcrossAYearsEnd() {
        let november = Month(containing: day("2025-11-11"))
        #expect(Month(containing: day("2026-02-01")).months(since: november) == 3)
        #expect(november.months(since: Month(containing: day("2026-02-01"))) == -3)
        #expect(november.months(since: november) == 0)
    }

    @Test func aMonthHoldsEachOfItsDaysInOrder() {
        let august = Month(containing: day("2026-08-20"))
        #expect(august.days.count == 31)
        #expect(august.days.last == day("2026-08-31"))
        #expect(Month(containing: day("2026-02-10")).days.count == 28)
        #expect(Month(containing: day("2028-02-10")).days.count == 29)
        #expect(Month(containing: day("2026-09-30")).days.count == 30)
    }

    @Test func aMonthMovesByMonthsAcrossYears() {
        let august = Month(containing: day("2026-08-20"))
        #expect(august.adding(months: 1).first == day("2026-09-01"))
        #expect(august.adding(months: -8).first == day("2025-12-01"))
        #expect(august.adding(months: 17).first == day("2028-01-01"))
        #expect(august.adding(months: 0) == august)
    }

    @Test func monthsAreInTheOrderOfTheirDays() {
        let august = Month(containing: day("2026-08-20"))
        #expect(august < august.adding(months: 1))
        #expect(august.adding(months: -12) < august)
        #expect(Month(containing: day("2026-08-01")) == Month(containing: day("2026-08-31")))
    }
}
