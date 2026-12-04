import Core
import Foundation
import Testing
import Training

/// The README's last "Data rules" bullet (owner 2026-11-25): cardio on a day with a session goes with that session,
/// the first of the day; cardio on a day with none keeps its own row; a run never shows twice.
struct CardioFoldTests {
    private static let chicago = TimeZone(identifier: "America/Chicago") ?? .gmt

    private static func day(_ iso: String) throws -> Day { try #require(Day(iso: iso)) }

    /// `iso` at `hour`:`minute` in `zone`.
    private static func moment(_ iso: String, _ hour: Int, _ minute: Int = 0, in zone: TimeZone = chicago) throws
        -> Date
    {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        let parts = iso.split(separator: "-").compactMap { Int($0) }
        return try #require(
            calendar.date(
                from: DateComponents(year: parts[0], month: parts[1], day: parts[2], hour: hour, minute: minute)))
    }

    private static func workout(_ iso: String, at hour: Int, _ minute: Int = 0, in zone: TimeZone = chicago) throws
        -> WorkoutRecord
    {
        let start = try moment(iso, hour, minute, in: zone)
        return WorkoutRecord(
            week: 1,
            sessionID: "s",
            startedAt: start,
            zone: zone,
            finishedAt: start.addingTimeInterval(3_600),
            id: UUID()
        )
    }

    private static func run(_ iso: String) throws -> LoggedRun {
        LoggedRun(day: try day(iso), meters: 5_000, seconds: 1_680)
    }

    @Test func noRunsFoldNothing() throws {
        let workout = try Self.workout("2026-08-16", at: 7)
        let fold = CardioFold(runs: [], workouts: [workout])
        #expect(fold.runs(with: workout).isEmpty)
        #expect(fold.ownDays.isEmpty)
    }

    @Test func aRunOnAWorkoutsDayGoesWithIt() throws {
        let workout = try Self.workout("2026-08-16", at: 7)
        let run = try Self.run("2026-08-16")
        let fold = CardioFold(runs: [run], workouts: [workout])
        #expect(fold.runs(with: workout) == [run])
        #expect(fold.ownDays.isEmpty)
    }

    /// Two workouts that day: the one started first, whichever was logged first.
    @Test func twoWorkoutsThatDayGiveItToTheEarlier() throws {
        let evening = try Self.workout("2026-08-16", at: 18)
        let morning = try Self.workout("2026-08-16", at: 6)
        let run = try Self.run("2026-08-16")
        let fold = CardioFold(runs: [run], workouts: [evening, morning])
        #expect(fold.runs(with: morning) == [run])
        #expect(fold.runs(with: evening).isEmpty)
    }

    /// Both go with the day's workout, in the order logged: the read gives them newest first.
    @Test func twoRunsOnOneDayBothGoWithIt() throws {
        let workout = try Self.workout("2026-08-16", at: 7)
        let first = try Self.run("2026-08-16")
        let second = try Self.run("2026-08-16")
        let fold = CardioFold(runs: [second, first], workouts: [workout])
        #expect(fold.runs(with: workout) == [first, second])
    }

    /// Own days, newest first, as the read gives them.
    @Test func aRunOnADayWithNoWorkoutIsOwnDay() throws {
        let workout = try Self.workout("2026-08-16", at: 7)
        let later = try Self.run("2026-08-20")
        let earlier = try Self.run("2026-08-14")
        let fold = CardioFold(runs: [later, earlier], workouts: [workout])
        #expect(fold.ownDays == [later, earlier])
        #expect(fold.runs(with: workout).isEmpty)
    }

    /// Half past midnight in Tokyo is the afternoon before in GMT: the workout counts for its own zone's day.
    @Test func aWorkoutJustAfterMidnightCountsForThatDay() throws {
        let tokyo = try #require(TimeZone(identifier: "Asia/Tokyo"))
        let workout = try Self.workout("2026-08-17", at: 0, 30, in: tokyo)
        let run = try Self.run("2026-08-17")
        let fold = CardioFold(runs: [run, try Self.run("2026-08-16")], workouts: [workout])
        #expect(fold.runs(with: workout) == [run])
        #expect(fold.ownDays.map(\.day) == [try Self.day("2026-08-16")])
    }

    @Test func everyRunLandsExactlyOnce() throws {
        let workouts = [
            try Self.workout("2026-08-16", at: 18), try Self.workout("2026-08-16", at: 6),
            try Self.workout("2026-08-18", at: 7),
        ]
        let runs = try ["2026-08-19", "2026-08-18", "2026-08-17", "2026-08-16", "2026-08-16"].map(Self.run)
        let fold = CardioFold(runs: runs, workouts: workouts)
        let landed = workouts.flatMap(fold.runs(with:)) + fold.ownDays
        #expect(landed.count == runs.count)
        #expect(Set(landed.map(\.id)) == Set(runs.map(\.id)))
    }

    /// Two workouts started the same moment: the lower id, so the pick never depends on the read's order.
    @Test func twoWorkoutsStartedTogetherGiveItToTheLowerID() throws {
        let one = try Self.workout("2026-08-16", at: 7)
        let other = WorkoutRecord(
            week: 1, sessionID: "t", startedAt: one.startedAt, zone: one.zone, finishedAt: one.finishedAt, id: UUID())
        let run = try Self.run("2026-08-16")
        let (lower, higher) = (one.id?.uuidString ?? "") < (other.id?.uuidString ?? "") ? (one, other) : (other, one)

        for workouts in [[one, other], [other, one]] {
            let fold = CardioFold(runs: [run], workouts: workouts)
            #expect(fold.runs(with: lower) == [run])
            #expect(fold.runs(with: higher).isEmpty)
        }
    }

    /// A day's runs, oldest first, whether or not a workout was done that day; the read gives them newest first.
    @Test func aDaysRunsAreOldestFirst() throws {
        let workout = try Self.workout("2026-08-16", at: 7)
        let (first, second) = (try Self.run("2026-08-16"), try Self.run("2026-08-16"))
        let (restFirst, restSecond) = (try Self.run("2026-08-15"), try Self.run("2026-08-15"))
        let fold = CardioFold(runs: [restSecond, restFirst, second, first], workouts: [workout])

        #expect(fold.runs(on: try Self.day("2026-08-16")) == [first, second])
        #expect(fold.runs(on: try Self.day("2026-08-15")) == [restFirst, restSecond])
        #expect(fold.runs(on: try Self.day("2026-08-14")).isEmpty)
    }

    /// A record never stored has no id: it is never a day's first, whatever the day holds.
    @Test func aRecordWithNoIDGetsNoRun() throws {
        let unsaved = WorkoutRecord(
            week: 1, sessionID: "s", startedAt: try Self.moment("2026-08-16", 7), zone: Self.chicago, id: nil)
        let fold = CardioFold(runs: [try Self.run("2026-08-16")], workouts: [])
        #expect(fold.runs(with: unsaved).isEmpty)
    }
}
