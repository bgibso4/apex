import Core
import Foundation
import Testing

/// The app's clock under `-Today`: the real one moved by whole days, so its day is the day asked for and its time of
/// day the real one.
struct LaunchClockTests {
    private let zone = TimeZone(identifier: "America/Chicago") ?? .gmt
    /// Saturday 2026-12-05, 3:30 pm in Chicago: the day a journey first failed on a rest day.
    private let saturday = Date(timeIntervalSince1970: 1_796_506_200)  // 2026-12-05T21:30:00Z

    private func timeOfDay(_ date: Date) -> DateComponents {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        return calendar.dateComponents([.hour, .minute, .second], from: date)
    }

    @Test func withNoDayItIsTheRealClock() {
        let clock = LaunchClock(today: nil, now: saturday, in: zone)

        #expect(clock.now(at: saturday) == saturday)
    }

    @Test func itsDayIsTheDayAskedForAtTheRealTimeOfDay() throws {
        let thursday = try #require(Day(iso: "2026-08-20"))
        let clock = LaunchClock(today: thursday, now: saturday, in: zone)

        let moved = clock.now(at: saturday)

        #expect(Day(moved, in: zone) == thursday)
        // Across the change from daylight time to standard time the wall clock is kept, not the hours.
        #expect(timeOfDay(moved) == timeOfDay(saturday))
    }

    /// Time goes on as it does: a minute later on the real clock is a minute later on this one, and midnight
    /// passes into the next day.
    @Test func itRunsOnFromThere() throws {
        let thursday = try #require(Day(iso: "2026-08-20"))
        let clock = LaunchClock(today: thursday, now: saturday, in: zone)

        #expect(clock.now(at: saturday.addingTimeInterval(60)).timeIntervalSince(clock.now(at: saturday)) == 60)
        #expect(Day(clock.now(at: saturday.addingTimeInterval(9 * 3600)), in: zone) == thursday.adding(days: 1))
    }
}
