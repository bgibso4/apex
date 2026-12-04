import Core
import Foundation
import ScreenModels
import Store
import Testing
import Training

/// Runs logged on the Run tab in History (History Demo; the README's last "Data rules" bullet): folded into the
/// row of their day's first workout as a third line, or on their own row on a day with none, grouped by the program
/// run their date falls in, never counted as sessions.
struct HistoryCardioTests {
    private struct Unexpected: Error {}

    private static let zone = TimeZone(identifier: "America/Chicago") ?? .gmt
    private static let heavyPull = "upper-strength-heavy-pull"
    private static let runAndHips = "run-hips"
    private static let power = "athletic-power-conditioning"
    private let store: Store

    init() throws {
        store = try Store(.inMemory)
    }

    private static func day(_ iso: String) throws -> Day { try #require(Day(iso: iso)) }

    /// `iso` at `hour` in Chicago.
    private static func moment(_ iso: String, _ hour: Int) throws -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        let parts = iso.split(separator: "-").compactMap { Int($0) }
        return try #require(
            calendar.date(from: DateComponents(year: parts[0], month: parts[1], day: parts[2], hour: hour)))
    }

    private func start(_ program: String, on iso: String) throws {
        try store.startRun(of: program, on: try Self.day(iso))
    }

    private func done(
        _ session: String, week: Int, on iso: String, at hour: Int = 7, _ sets: [String: [SetValues]] = [:]
    ) throws {
        let start = try Self.moment(iso, hour)
        try store.startWorkout(week: week, sessionID: session, at: start, in: Self.zone)
        for (exercise, values) in sets {
            for (index, set) in values.enumerated() {
                try store.logSet(exerciseID: exercise, number: index + 1, values: set, at: start, in: Self.zone)
            }
        }
        try store.finishWorkout(at: start.addingTimeInterval(3_600))
    }

    /// Logs 5 km (3.1 mi) in 28 minutes on `iso`.
    @discardableResult
    private func ran(on iso: String) throws -> LoggedRun {
        let run = LoggedRun(day: try Self.day(iso), meters: 5_000, seconds: 28 * 60)
        try store.saveRun(run)
        return run
    }

    private func groups(_ model: HistoryModel) throws -> [HistoryGroup] {
        guard case .groups(let groups) = model.content else { throw Unexpected() }
        return groups
    }

    private func rows(_ model: HistoryModel) throws -> [HistoryRow] {
        try groups(model).flatMap(\.cards).flatMap(\.rows)
    }

    @Test func aRunOnAWorkoutsDayIsItsRowsThirdLine() throws {
        try start("pillars", on: "2026-08-16")
        try done(Self.power, week: 1, on: "2026-08-16")
        try done(Self.heavyPull, week: 1, on: "2026-08-17")
        try ran(on: "2026-08-16")

        let rows = try rows(HistoryModel(storage: store))

        #expect(rows.map(\.title) == ["Upper Strength · Heavy Pull", "Athletic Power & Conditioning"])
        #expect(rows.map(\.cardio.count) == [0, 1])
        #expect(rows.last?.cardio.first?.kind == "Run")
        #expect(rows.last?.cardio.first?.detail == "3.1 mi · 28 min")
    }

    /// Two sessions that day: the run goes with the first, never shown twice.
    @Test func twoSessionsThatDayGiveItToTheFirst() throws {
        try start("pillars", on: "2026-08-16")
        try done(Self.heavyPull, week: 1, on: "2026-08-18", at: 6)
        try done(Self.runAndHips, week: 1, on: "2026-08-18", at: 18)
        try ran(on: "2026-08-18")

        let rows = try rows(HistoryModel(storage: store))

        #expect(rows.map(\.title) == ["Run + Hips", "Upper Strength · Heavy Pull"])
        #expect(rows.map(\.cardio.count) == [0, 1])
    }

    /// A day with no session: its own row, "Run" and its distance and time, the date, no time, no PR, no Moved.
    @Test func aRunOnADayWithNoWorkoutIsItsOwnRowByDate() throws {
        try start("pillars", on: "2026-08-16")
        try done(Self.power, week: 1, on: "2026-08-16")
        try done(Self.heavyPull, week: 1, on: "2026-08-18")
        let run = try ran(on: "2026-08-17")

        let rows = try rows(HistoryModel(storage: store))

        #expect(rows.map(\.title) == ["Upper Strength · Heavy Pull", "Run", "Athletic Power & Conditioning"])
        let row = rows[1]
        #expect(row.sets == "3.1 mi · 28 min")
        #expect(row.date == "Mon, Aug 17")
        #expect(row.records == nil)
        #expect(row.time == nil)
        #expect(!row.isMoved)
        #expect(row.cardio.isEmpty)
        #expect(row.workoutID == nil)
        #expect(row.runID == run.id)
    }

    /// A run row sits in the group of the program run its date falls in; one before every run, in the oldest
    /// (NEEDS BEN 2).
    @Test func aRunRowIsGroupedInTheRunItsDateFallsIn() throws {
        try start("pillars-hypertrophy", on: "2026-07-05")
        try done(Self.power, week: 1, on: "2026-07-05")
        try start("pillars", on: "2026-08-02")
        try done(Self.power, week: 2, on: "2026-08-09")
        try ran(on: "2026-08-05")
        try ran(on: "2026-07-20")
        try ran(on: "2026-07-01")

        let groups = try groups(HistoryModel(storage: store))

        #expect(groups.map(\.title) == ["Pillars · Aug 2", "Pillars Hypertrophy · Jul 5"])
        let dates = groups.map { $0.cards.flatMap(\.rows).map(\.date) }
        #expect(dates[0] == ["Sun, Aug 9", "Wed, Aug 5"])
        #expect(dates[1] == ["Mon, Jul 20", "Sun, Jul 5", "Wed, Jul 1"])
    }

    /// The group counts sessions only, as the demo's lean build does.
    @Test func theCountIsSessionsOnly() throws {
        try start("pillars", on: "2026-08-16")
        try done(Self.power, week: 1, on: "2026-08-16")
        try ran(on: "2026-08-17")

        #expect(try groups(HistoryModel(storage: store)).map(\.count) == ["1 session"])
    }

    /// Runs keeps the run rows, the run sessions and the sessions with a run folded in.
    @Test func theRunsPillKeepsEveryRun() throws {
        try start("pillars", on: "2026-08-16")
        try done(Self.power, week: 1, on: "2026-08-16")
        try done(Self.heavyPull, week: 1, on: "2026-08-17")
        try done(Self.runAndHips, week: 1, on: "2026-08-18")
        try ran(on: "2026-08-16")
        try ran(on: "2026-08-19")
        let model = HistoryModel(storage: store)

        model.pill = .runs

        #expect(try rows(model).map(\.title) == ["Run", "Run + Hips", "Athletic Power & Conditioning"])
    }

    /// PRs keeps no run row, and a session it drops takes its folded run with it: the run never moves to a row.
    @Test func thePRsPillDropsARunWithItsSessionAndKeepsNoRunRow() throws {
        try start("pillars", on: "2026-08-16")
        try done(Self.power, week: 1, on: "2026-08-16", ["back-squat": [SetValues(pounds: 225, reps: 5)]])
        try done(Self.power, week: 2, on: "2026-08-23", ["back-squat": [SetValues(pounds: 235, reps: 5)]])
        try ran(on: "2026-08-16")
        try ran(on: "2026-08-20")
        let model = HistoryModel(storage: store)

        model.pill = .records

        #expect(try rows(model).map(\.date) == ["Sun, Aug 23"])
        #expect(try rows(model).map(\.cardio.count) == [0])
        model.pill = .upper
        #expect(model.content == .nothingMatches)
    }

    /// Body part, Session and Exercise never keep a run row; Program keeps it by its group's program.
    @Test func theFilterKeepsARunRowOnlyByItsProgram() throws {
        try start("pillars", on: "2026-08-16")
        try done(Self.power, week: 1, on: "2026-08-16", ["back-squat": [SetValues(pounds: 225, reps: 5)]])
        try ran(on: "2026-08-17")
        let model = HistoryModel(storage: store)

        model.toggle("legs", in: .bodyPart)
        #expect(try rows(model).map(\.title) == ["Athletic Power & Conditioning"])
        model.reset()
        model.toggle("pillars", in: .program)
        #expect(try rows(model).map(\.title) == ["Run", "Athletic Power & Conditioning"])
        model.reset()
        model.toggle("pillars-hypertrophy", in: .program)
        #expect(model.content == .nothingMatches)
    }

    /// A run row matches its title, "Run" (NEEDS BEN 4), and nothing else.
    @Test func theSearchFindsARunRowByItsTitle() throws {
        try start("pillars", on: "2026-08-16")
        try done(Self.power, week: 1, on: "2026-08-16", ["back-squat": [SetValues(pounds: 225, reps: 5)]])
        try ran(on: "2026-08-17")
        let model = HistoryModel(storage: store)

        model.query = "run"
        #expect(try rows(model).map(\.title) == ["Run"])
        model.query = "squat"
        #expect(try rows(model).map(\.title) == ["Athletic Power & Conditioning"])
    }

    /// Show N counts the rows the list holds, run rows too (the demo's `nSess`).
    @Test func showNCountsRunRows() throws {
        try start("pillars", on: "2026-08-16")
        try done(Self.power, week: 1, on: "2026-08-16")
        try ran(on: "2026-08-17")

        #expect(HistoryModel(storage: store).showLabel == "Show 2 sessions")
    }

    /// Runs and no workout: History has something to show, in one group of its own (no program run to put them
    /// in: a default, not designed).
    @Test func onlyRunsAreGroupsNotNoHistory() throws {
        try ran(on: "2026-08-17")
        try ran(on: "2026-08-15")

        let groups = try groups(HistoryModel(storage: store))

        #expect(groups.map(\.title) == ["Runs"])
        #expect(groups.map(\.count) == [nil])
        #expect(groups.flatMap(\.cards).flatMap(\.rows).map(\.date) == ["Mon, Aug 17", "Sat, Aug 15"])
    }

    @Test func aFailedRunsReadIsTheFailure() throws {
        try start("pillars", on: "2026-08-16")
        try done(Self.power, week: 1, on: "2026-08-16")
        let storage = FailingStorage(store)
        storage.failsRunsRead = true
        guard case .failed = HistoryModel(storage: storage).content else { throw Unexpected() }
    }

    /// A run row's tap opens the run; a workout's never does.
    @Test func aRunRowOpensTheRun() throws {
        try start("pillars", on: "2026-08-16")
        try done(Self.power, week: 1, on: "2026-08-16")
        let run = try ran(on: "2026-08-17")
        let model = HistoryModel(storage: store)
        var runs: [UUID] = []
        model.openRun = { runs.append($0) }

        for row in try rows(model) { model.open(row) }

        #expect(runs == [run.id])
    }
}
