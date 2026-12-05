import Core
import Foundation
import ScreenModels
import Testing
import Training

/// An exercise's rep records, worked out from its sessions and never stored (exercise-detail-notes, "Rep records";
/// plan 2026-12-02-exercise-detail, rule 1: judged as the live workout judges a PR).
struct RepRecordsTests {
    private let today = day("2026-11-11")

    /// A session of sets (pounds, reps) on `iso`.
    private func session(_ iso: String, _ sets: (Double, Int)...) -> ExerciseSession {
        ExerciseSession(
            workoutID: UUID(),
            day: day(iso),
            sets: sets.map { SetValues(pounds: $0.0, reps: $0.1) },
            rpe: nil,
            program: "Pillars",
            isDeload: false,
            hasRecord: false,
            measures: .standard
        )
    }

    /// A load added to the body is signed on Exercise detail's records, "+55" (issue 375).
    @Test func aLoadAddedToTheBodyIsSigned() {
        let added = RepRecords(
            of: [session("2026-08-17", (55, 5))], today: today, measures: .standard, load: .added)
        #expect(added.standing.map(\.weightText) == ["+55"])
    }

    /// `sessions` given newest first, as the rows are.
    private func records(_ sessions: ExerciseSession...) -> RepRecords {
        RepRecords(of: sessions, today: today, measures: .standard, load: .total)
    }

    private func standing(_ records: RepRecords) -> [String] {
        records.standing.map { "\($0.reps) · \($0.pounds)" }
    }

    /// The first set of a count is its first record.
    @Test func theFirstSetOfACountIsItsFirstRecord() {
        let records = records(session("2026-06-01", (270, 8)))

        #expect(standing(records) == ["8 · 270.0"])
        #expect(records.history.map(\.gain) == [nil])
    }

    /// A set belongs to the largest tracked count at or under its reps: six reps is a 5-rep set.
    @Test func aSetOfSixIsAFiveRepSet() {
        #expect(standing(records(session("2026-06-01", (300, 6)))) == ["5 · 300.0"])
    }

    /// A later, heavier set of the count is a record with its gain in pounds; the one it beat is beaten.
    @Test func aHeavierSetBeatsTheRecord() {
        let records = records(session("2026-07-01", (290, 5)), session("2026-06-01", (270, 5)))

        #expect(standing(records) == ["5 · 290.0"])
        #expect(records.history.map(\.gain) == [20, nil])
        #expect(records.history.map(\.isStanding) == [true, false])
    }

    /// A count's record is the heaviest of any set of that many reps or more (the PR rule): a heavier 8 beats the
    /// 5 and takes its row, and a 5 must then beat that 8 to be a record.
    @Test func aHeavierHigherCountBeatsALowerOne() {
        let records = records(
            session("2026-08-01", (305, 5)),
            session("2026-07-01", (300, 8)),
            session("2026-06-01", (290, 5))
        )

        #expect(standing(records) == ["5 · 305.0", "8 · 300.0"])
        #expect(records.history.map(\.reps) == [5, 8, 5])
        #expect(records.history.map(\.gain) == [5, nil, nil])
        #expect(records.history.map(\.isStanding) == [true, true, false])
    }

    /// A set no heavier than the record for its count sets nothing.
    @Test func aSetThatDoesNotBeatTheRecordSetsNothing() {
        let records = records(session("2026-07-01", (270, 8)), session("2026-06-01", (300, 8)))

        #expect(records.history.count == 1)
    }

    /// New: set within the 14 days up to today; not on the 15th day back.
    @Test func newIsTheLastTwoWeeks() {
        #expect(records(session("2026-10-29", (300, 5))).standing.map(\.isNew) == [true])
        #expect(records(session("2026-10-28", (300, 5))).standing.map(\.isNew) == [false])
    }

    /// The latest standing record leads the Rep records page; the newest first, a lower count first on one day.
    @Test func theLatestIsTheNewestStandingRecord() {
        let records = records(
            session("2026-08-01", (250, 12), (300, 3)),
            session("2026-07-01", (280, 8))
        )

        #expect(records.latest.map(\.reps) == 3)
        #expect(records.history.map(\.reps) == [3, 12, 8])
    }

    /// Nothing of weight and reps logged: no records.
    @Test func withNoSetOfWeightThereAreNone() {
        let bodyweight = ExerciseSession(
            workoutID: UUID(),
            day: day("2026-06-01"),
            sets: [SetValues(reps: 12)],
            rpe: nil,
            program: "Pillars",
            isDeload: false,
            hasRecord: false,
            measures: .standard
        )

        #expect(RepRecords(of: [bodyweight], today: today, measures: .standard, load: .total).standing.isEmpty)
        #expect(RepRecords(of: [], today: today, measures: .standard, load: .total).latest == nil)
    }

    /// The Rep records page: under the latest, every other tracked count with its standing weight, "–" with none
    /// (turn 18a).
    @Test func theOtherCountsAreEveryTrackedOne() {
        let records = records(session("2026-08-01", (300, 3)), session("2026-07-01", (280, 8)))

        #expect(records.others.map(\.reps) == [1, 5, 8, 12, 15])
        #expect(records.others.map(\.weight) == [nil, nil, "280", nil, nil])
    }

    /// History by year, the newest first, narrowed to one count by the menu.
    @Test func historyIsByYearAndCanBeNarrowed() {
        let records = records(
            session("2026-02-01", (300, 3)),
            session("2025-12-01", (280, 8)),
            session("2025-11-01", (270, 3))
        )

        #expect(records.years(reps: nil).map(\.year) == ["2026", "2025"])
        #expect(records.years(reps: nil).map { $0.records.count } == [1, 2])
        #expect(records.years(reps: 3).flatMap { $0.records.map(\.pounds) } == [300, 270])
    }

    /// Two workouts on one day are walked in the order they were done: the later one beats the earlier.
    @Test func twoWorkoutsOnOneDayKeepTheirOrder() {
        let records = records(session("2026-06-01", (290, 5)), session("2026-06-01", (270, 5)))

        #expect(records.history.map(\.pounds) == [290, 270])
        #expect(records.history.map(\.gain) == [20, nil])
    }
}
