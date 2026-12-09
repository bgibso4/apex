import Foundation
import Testing

@testable import ScreenModels

/// How the Backup screens say a moment, a size and a count, on the phone's clock and in its zone.
struct BackupWordsTests {
    /// Thursday 2026-08-20, 2:00 PM in GMT.
    private let now = Date(timeIntervalSince1970: 1_787_234_400)
    private var words: BackupWords { BackupWords(now: now, zone: .gmt) }

    private func hoursAgo(_ hours: Double) -> Date { now.addingTimeInterval(-hours * 3600) }

    @Test func todayAndYesterdayAreSaidSoAndEarlierDaysByTheirDate() {
        #expect(words.moment(hoursAgo(6.3)) == "Today, 7:42 AM")
        #expect(words.moment(hoursAgo(20)) == "Yesterday, 6:00 PM")
        #expect(words.moment(hoursAgo(72)) == "Mon, Aug 17, 2:00 PM")
        #expect(words.dayInASentence(hoursAgo(1)) == "today")
        #expect(words.dayInASentence(hoursAgo(20)) == "yesterday")
        #expect(words.dayInASentence(hoursAgo(72)) == "Mon, Aug 17")
    }

    @Test func theDayIsThePhonesZones() throws {
        // 11 PM Wednesday in GMT is 8 AM Thursday in Tokyo, where it is 11 PM Thursday now.
        let tokyo = BackupWords(now: now, zone: try #require(TimeZone(identifier: "Asia/Tokyo")))
        #expect(words.moment(hoursAgo(15)) == "Yesterday, 11:00 PM")
        #expect(tokyo.moment(hoursAgo(15)) == "Today, 8:00 AM")
    }

    @Test func aSizeIsTheFilesAppsAndACountAgreesWithItsNumber() {
        #expect(BackupWords.size(2_100_000) == "2.1 MB")
        #expect(BackupWords.size(2_000_000) == "2.0 MB")
        #expect(BackupWords.size(12_340_000) == "12.3 MB")
        #expect(BackupWords.count(1, "copy", "copies") == "1 copy")
        #expect(BackupWords.count(14, "copy", "copies") == "14 copies")
    }
}
