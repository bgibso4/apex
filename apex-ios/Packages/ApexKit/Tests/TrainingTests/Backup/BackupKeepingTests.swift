import Foundation
import Testing

@testable import Training

/// Which copies stay (Ben, 2026-12-07: "sounds good"): the newest 10, and the newest of each day for the last 30.
struct BackupKeepingTests {
    /// Noon in New York on 2026-12-07.
    private let now = Date(timeIntervalSince1970: 1_796_662_800)
    private let calendar: Calendar

    init() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "America/New_York"))
        self.calendar = calendar
    }

    private func copy(hoursAgo hours: Double) throws -> BackupCopy {
        try #require(BackupCopy(name: BackupCopy.name(at: now.addingTimeInterval(-hours * 3600)), bytes: 1))
    }

    private func copies(hoursAgo hours: [Double]) throws -> [BackupCopy] {
        try hours.map { try copy(hoursAgo: $0) }
    }

    @Test func tenOrFewerCopiesAreAllKept() throws {
        let copies = try copies(hoursAgo: (0..<10).map { Double($0) * 100 })
        #expect(BackupKeeping.removed(from: copies, now: now, calendar: calendar).isEmpty)
    }

    @Test func pastTheNewestTenOnlyTheNewestOfEachDayStays() throws {
        // Twelve copies an hour apart this morning, then two on one day a week back.
        let recent = try copies(hoursAgo: (0..<12).map(Double.init))
        let weekBack = try copies(hoursAgo: [24 * 7, 24 * 7 + 1])
        let removed = BackupKeeping.removed(from: recent + weekBack, now: now, calendar: calendar)
        // The eleventh and twelfth (2:00 and 1:00) are today's, whose newest is among the ten already.
        #expect(Set(removed) == [recent[10], recent[11], weekBack[1]])
    }

    @Test func aDayOlderThanThirtyDaysKeepsNothingPastTheNewestTen() throws {
        let recent = try copies(hoursAgo: (0..<10).map(Double.init))
        let day29 = try copy(hoursAgo: 24 * 29)
        let day31 = try copy(hoursAgo: 24 * 31)
        let removed = BackupKeeping.removed(from: recent + [day29, day31], now: now, calendar: calendar)
        #expect(removed == [day31])
    }

    @Test func theDayIsThePhonesLocalDay() throws {
        // 23:30 on the 5th and 00:30 on the 6th in New York are two days there, one day (the 6th) in UTC.
        let late = try copy(hoursAgo: 12.5 + 24)
        let early = try copy(hoursAgo: 11.5 + 24)
        let newest = try copies(hoursAgo: (0..<10).map { Double($0) / 10 })
        let removed = BackupKeeping.removed(from: newest + [late, early], now: now, calendar: calendar)
        #expect(removed.isEmpty)
    }

    @Test func theOrderTheyAreListedInDoesNotMatter() throws {
        let copies = try copies(hoursAgo: (0..<15).map(Double.init))
        #expect(
            Set(BackupKeeping.removed(from: copies.reversed(), now: now, calendar: calendar))
                == Set(BackupKeeping.removed(from: copies, now: now, calendar: calendar)))
    }
}
