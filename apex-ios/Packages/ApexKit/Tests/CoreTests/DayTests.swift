import Core
import Foundation
import Testing

struct DayTests {
    @Test func theDayIsTheCalendarsNotGMTs() throws {
        let gmt = try calendar(in: "GMT")
        let instant = try #require(gmt.date(from: DateComponents(year: 2026, month: 8, day: 21, hour: 2)))

        #expect(Day(instant, in: try #require(TimeZone(identifier: "America/Toronto"))) == Day(iso: "2026-08-20"))
        #expect(Day(instant, in: .gmt) == Day(iso: "2026-08-21"))
    }

    /// Today comes from an instant and a run's first day from text: the two must be the same value for the same
    /// day, or no week is ever found. In Havana the clocks skip midnight on 2026-03-08, so that day starts at 01:00.
    @Test func aDayWhoseClocksSkipMidnightIsStillThatDay() throws {
        let gmt = try calendar(in: "GMT")
        let instant = try #require(gmt.date(from: DateComponents(year: 2026, month: 3, day: 8, hour: 15)))
        let havana = try #require(TimeZone(identifier: "America/Havana"))

        let day = Day(instant, in: havana)

        #expect(day == Day(iso: "2026-03-08"))
        #expect(day.days(since: try #require(Day(iso: "2026-03-07"))) == 1)
    }

    @Test func aZoneAheadOfGMTIsAlreadyOnTheNextDay() throws {
        let gmt = try calendar(in: "GMT")
        let instant = try #require(gmt.date(from: DateComponents(year: 2026, month: 12, day: 31, hour: 20)))

        #expect(Day(instant, in: try #require(TimeZone(identifier: "Asia/Tokyo"))).iso == "2027-01-01")
    }

    /// A system date picker reads the phone's zone: the day's midnight there is that day there, west or east of GMT.
    @Test(arguments: ["America/New_York", "GMT", "Asia/Tokyo", "Pacific/Kiritimati"])
    func itsMidnightInAZoneIsTheSameDayReadThere(zone: String) throws {
        let day = try #require(Day(iso: "2026-08-18"))
        let there = try #require(TimeZone(identifier: zone))
        let midnight = day.midnight(in: there)

        #expect(Day(midnight, in: there) == day)
        #expect(
            try calendar(in: zone).dateComponents([.day, .hour, .minute], from: midnight)
                == DateComponents(day: 18, hour: 0, minute: 0))
    }

    @Test func isoRoundTrips() {
        #expect(Day(iso: "2026-08-03")?.iso == "2026-08-03")
    }

    @Test(arguments: [
        "", "2026-13-45", "2026-02-30", "2026-8-3", "20260803", "2026-08-03T00:00:00Z", " 2026-08-03", "2026-08-0３",
    ])
    func whatIsNotADayIsNil(text: String) {
        #expect(Day(iso: text) == nil)
    }

    @Test func daysBetween() throws {
        #expect(try day("2026-08-20").days(since: try day("2026-08-03")) == 17)
        #expect(try day("2026-08-03").days(since: try day("2026-08-20")) == -17)
        #expect(try day("2026-03-01").days(since: try day("2026-02-28")) == 1)
        // Across the night the clocks go back in North America: still two days.
        #expect(try day("2026-11-02").days(since: try day("2026-10-31")) == 2)
    }

    @Test func daysAreOrdered() throws {
        #expect(try day("2026-08-03") < day("2026-08-20"))
        #expect(try day("2025-12-31") < day("2026-01-01"))
        #expect(try !(day("2026-08-20") < day("2026-08-20")))
    }

    @Test func aDayAFewDaysOn() throws {
        #expect(try day("2026-08-03").adding(days: 14) == day("2026-08-17"))
        #expect(try day("2026-08-03").adding(days: 77) == day("2026-10-19"))
        #expect(try day("2026-08-03").adding(days: 0) == day("2026-08-03"))
        #expect(try day("2026-03-01").adding(days: -1) == day("2026-02-28"))
        // Across the night the clocks go back in North America: still the day after.
        #expect(try day("2026-10-31").adding(days: 2) == day("2026-11-02"))
    }

    @Test(arguments: [
        ("2026-08-02", Weekday.sunday), ("2026-08-03", .monday), ("2026-08-04", .tuesday), ("2026-08-05", .wednesday),
        ("2026-08-06", .thursday), ("2026-08-07", .friday), ("2026-08-08", .saturday),
    ])
    func aDayHasItsWeekday(iso: String, weekday: Weekday) throws {
        #expect(try day(iso).weekday == weekday)
    }

    /// A day has no time zone, so it is written the same wherever the machine is.
    @Test func aDayIsWrittenOnItsOwnCalendar() throws {
        let english = Locale(identifier: "en_US")
        var honolulu = Date.FormatStyle(locale: english).month(.abbreviated).day()
        honolulu.timeZone = try #require(TimeZone(identifier: "Pacific/Honolulu"))

        #expect(try day("2026-08-03").formatted(honolulu) == "Aug 3")
        #expect(try day("2026-12-31").formatted(Date.FormatStyle(locale: english).day()) == "31")
    }

    private func day(_ iso: String) throws -> Day {
        try #require(Day(iso: iso))
    }

    private func calendar(in zone: String) throws -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: zone))
        return calendar
    }
}
