import Core
import Foundation
import ScreenModels
import Store
import Testing
import Training

/// History (History Demo; history-decisions, the Locked table): finished workouts, newest first, by run, with the
/// glance rows, the Moved tag, the time on a day with two, and the PRs each one set.
struct HistoryModelTests {
    private struct Unexpected: Error {}

    private static let zone = TimeZone(identifier: "America/Chicago") ?? .gmt
    private let store: Store

    init() throws {
        store = try Store(.inMemory)
    }

    /// `iso` at `hour` in Chicago.
    private static func moment(_ iso: String, _ hour: Int) throws -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        let parts = iso.split(separator: "-").compactMap { Int($0) }
        return try #require(
            calendar.date(from: DateComponents(year: parts[0], month: parts[1], day: parts[2], hour: hour)))
    }

    /// Starts a run of `program` on `iso`, ending the one before it.
    private func start(_ program: String, on iso: String) throws {
        try store.startRun(of: program, on: try #require(Day(iso: iso)))
    }

    /// Does `session` of `week` on `iso` at `hour`, logging `sets` (exercise, then each set's values), finished an
    /// hour later.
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

    private func groups(_ model: HistoryModel) throws -> [HistoryGroup] {
        guard case .groups(let groups) = model.content else { throw Unexpected() }
        return groups
    }

    private func rows(_ model: HistoryModel) throws -> [HistoryRow] {
        try groups(model).flatMap(\.cards).flatMap(\.rows)
    }

    private static let heavyPull = "upper-strength-heavy-pull"
    private static let runAndHips = "run-hips"
    private static let power = "athletic-power-conditioning"
    private static let squat = SetValues(pounds: 225, reps: 5)

    @Test func noWorkoutIsNoHistory() throws {
        #expect(HistoryModel(storage: store).content == .noHistory)
    }

    /// Ben, 2026-12-03 (decisions page, card 1): a run scheduled ahead and ended before it begins is never run, so
    /// History has no run of it. (History reads runs with a finished workout, so it never showed one: this holds
    /// it.)
    @Test func aRunEndedBeforeItBeginsIsNotInHistory() throws {
        try start("pillars", on: "2026-08-02")
        try done(Self.power, week: 1, on: "2026-08-02")
        try store.endRun(on: try #require(Day(iso: "2026-08-10")))
        try start("pillars-hypertrophy", on: "2026-08-30")
        try store.endRun(on: try #require(Day(iso: "2026-08-20")))
        #expect(try store.history().runs.map(\.run.programID) == ["pillars"])
        #expect(try groups(HistoryModel(storage: store)).count == 1)
    }

    @Test func aFailedReadIsTheFailureNeverNoHistory() throws {
        let storage = FailingStorage(store)
        storage.failsHistoryRead = true
        guard case .failed = HistoryModel(storage: storage).content else { throw Unexpected() }
    }

    /// Newest first, the run's group headed by its program and first day, counted.
    @Test func workoutsAreNewestFirstUnderTheirRun() throws {
        try start("pillars", on: "2026-08-16")
        try done(Self.power, week: 1, on: "2026-08-16", ["back-squat": [Self.squat]])
        try done(Self.heavyPull, week: 1, on: "2026-08-17")

        let model = HistoryModel(storage: store)
        let group = try #require(try groups(model).first)

        #expect(group.title == "Pillars · Aug 16")
        #expect(group.count == "2 sessions")
        #expect(try rows(model).map(\.title) == ["Upper Strength · Heavy Pull", "Athletic Power & Conditioning"])
        let row = try #require(try rows(model).last)
        #expect(row.date == "Sun, Aug 16")
        #expect(row.sets.hasPrefix("1 of "))
        #expect(row.records == nil)
        #expect(row.time == nil)
        #expect(!row.isMoved)
    }

    /// 9b: Monday's session done on Tuesday morning, Tuesday's that evening. Both show their time, newest first, and
    /// the moved one its tag.
    @Test func aDayWithTwoWorkoutsShowsEachOnesTimeAndTheMovedTag() throws {
        try start("pillars", on: "2026-08-16")
        try done(Self.heavyPull, week: 1, on: "2026-08-18", at: 6)
        try done(Self.runAndHips, week: 1, on: "2026-08-18", at: 18)

        let rows = try rows(HistoryModel(storage: store))

        #expect(rows.map(\.title) == ["Run + Hips", "Upper Strength · Heavy Pull"])
        #expect(rows.map(\.time) == ["6:00 PM", "6:00 AM"])
        #expect(rows.map(\.isMoved) == [false, true])
        #expect(rows.map(\.date) == ["Tue, Aug 18", "Tue, Aug 18"])
    }

    /// Moved compares with the run's dates: after a pause, a session on its new day is where the run put it.
    @Test func aSessionAPauseMovedIsNotMoved() throws {
        try start("pillars", on: "2026-08-16")
        try store.pauseRun(on: try #require(Day(iso: "2026-08-16")))
        try store.resumeRun(on: try #require(Day(iso: "2026-08-23")))
        try done(Self.heavyPull, week: 1, on: "2026-08-24")

        #expect(try rows(HistoryModel(storage: store)).map(\.isMoved) == [false])
    }

    /// A PR is judged against every workout before it, of any run; a first time sets none.
    @Test func aWorkoutsPRsAreJudgedAgainstEveryRunBefore() throws {
        try start("pillars", on: "2026-08-16")
        try done(Self.power, week: 1, on: "2026-08-16", ["back-squat": [Self.squat]])
        try start("pillars-hypertrophy", on: "2026-08-23")
        try done(Self.power, week: 1, on: "2026-08-23", ["back-squat": [SetValues(pounds: 220, reps: 5)]])
        try done(Self.power, week: 2, on: "2026-08-30", ["back-squat": [SetValues(pounds: 230, reps: 5)]])

        let model = HistoryModel(storage: store)

        #expect(try rows(model).map(\.records) == ["1 PR", nil, nil])
        #expect(try groups(model).map(\.title) == ["Pillars Hypertrophy · Aug 23", "Pillars · Aug 16"])
    }

    /// A block starts a card under its label; a new month inside a block starts one with none (2a).
    @Test func blocksAreLabelledAndAMonthStartsASilentCard() throws {
        try start("pillars", on: "2026-08-16")
        try done(Self.power, week: 3, on: "2026-08-30")
        try done(Self.runAndHips, week: 3, on: "2026-09-01")
        try done(Self.power, week: 6, on: "2026-09-20")

        let cards = try #require(try groups(HistoryModel(storage: store)).first).cards

        #expect(cards.map(\.label) == ["Strength · Sep 20", "Hypertrophy · Aug 16", nil])
        #expect(cards.map(\.rows.count) == [1, 1, 1])
    }

    @Test func aProgramOfOneBlockHasNoLabels() throws {
        try start("pillars-hypertrophy", on: "2026-08-16")
        try done(Self.power, week: 1, on: "2026-08-16")

        #expect(try groups(HistoryModel(storage: store)).first?.cards.map(\.label) == [nil])
    }

    /// The pills narrow by the session's kind, PRs by what it set; the count is the run's and goes while narrowed.
    @Test func thePillsNarrowTheList() throws {
        try start("pillars", on: "2026-08-16")
        try done(Self.power, week: 1, on: "2026-08-16", ["back-squat": [Self.squat]])
        try done(Self.heavyPull, week: 1, on: "2026-08-17")
        try done(Self.runAndHips, week: 1, on: "2026-08-18")
        try done(Self.power, week: 2, on: "2026-08-23", ["back-squat": [SetValues(pounds: 235, reps: 5)]])
        let model = HistoryModel(storage: store)

        model.pill = .upper
        #expect(try rows(model).map(\.title) == ["Upper Strength · Heavy Pull"])
        #expect(try groups(model).first?.count == nil)
        model.pill = .runs
        #expect(try rows(model).map(\.title) == ["Run + Hips"])
        model.pill = .records
        #expect(try rows(model).map(\.date) == ["Sun, Aug 23"])
        model.pill = .lower
        #expect(model.content == .nothingMatches)
    }

    /// An exercise swapped in or added and logged is the workout's as much as a planned one: the search finds it.
    @Test func theSearchFindsWhatWasSwappedInAndAdded() throws {
        try start("pillars", on: "2026-08-16")
        let start = try Self.moment("2026-08-17", 7)
        try store.startWorkout(week: 1, sessionID: Self.heavyPull, at: start, in: Self.zone)
        try store.swap("barbell-row", for: "lat-pulldown")
        try store.addToWorkout("face-pulls", plan: WorkoutChange.Plan(last: nil), order: nil)
        for exercise in ["lat-pulldown", "face-pulls"] {
            try store.logSet(exerciseID: exercise, number: 1, values: Self.squat, at: start, in: Self.zone)
        }
        try store.finishWorkout(at: start.addingTimeInterval(3_600))
        let model = HistoryModel(storage: store)

        model.query = "pulldown"
        #expect(try rows(model).map(\.title) == ["Upper Strength · Heavy Pull"])
        model.query = "face pulls"
        #expect(try rows(model).map(\.title) == ["Upper Strength · Heavy Pull"])
    }

    /// The search matches the session's name or an exercise logged in it, ignoring case.
    @Test func theSearchMatchesSessionsAndLifts() throws {
        try start("pillars", on: "2026-08-16")
        try done(Self.power, week: 1, on: "2026-08-16", ["back-squat": [Self.squat]])
        try done(Self.heavyPull, week: 1, on: "2026-08-17")
        let model = HistoryModel(storage: store)

        model.query = "  heavy "
        #expect(try rows(model).map(\.title) == ["Upper Strength · Heavy Pull"])
        model.query = "SQUAT"
        #expect(try rows(model).map(\.title) == ["Athletic Power & Conditioning"])
        model.query = "bench"
        #expect(model.content == .nothingMatches)
    }

    /// Inside a group picks widen (OR), across groups they narrow (AND); Show N counts what the list then holds.
    @Test func theFilterWidensInsideAGroupAndNarrowsAcross() throws {
        try start("pillars", on: "2026-08-16")
        try done(Self.power, week: 1, on: "2026-08-16", ["back-squat": [Self.squat]])
        try done(Self.heavyPull, week: 1, on: "2026-08-17", ["barbell-row": [SetValues(pounds: 155, reps: 8)]])
        try done(Self.runAndHips, week: 1, on: "2026-08-18")
        let model = HistoryModel(storage: store)
        #expect(model.showLabel == "Show 3 sessions")

        model.toggle("legs", in: .bodyPart)
        #expect(try rows(model).map(\.title) == ["Athletic Power & Conditioning"])
        #expect(model.showLabel == "Show 1 session")
        model.toggle("back", in: .bodyPart)
        #expect(try rows(model).count == 2)
        model.toggle("Upper", in: .session)
        #expect(try rows(model).map(\.title) == ["Upper Strength · Heavy Pull"])
        #expect(model.resetLabel == "Reset (3)")
        #expect(model.filter.count == 3)

        model.reset()
        #expect(model.resetLabel == "Reset")
        #expect(try rows(model).count == 3)
    }

    /// The sheet offers what History holds, Body part open to start; a group opens and closes in place.
    @Test func theSheetsGroupsOfferWhatHistoryHolds() throws {
        try start("pillars", on: "2026-08-16")
        try done(Self.power, week: 1, on: "2026-08-16", ["back-squat": [Self.squat]])
        try done(Self.heavyPull, week: 1, on: "2026-08-17", ["barbell-row": [SetValues(pounds: 155, reps: 8)]])
        let model = HistoryModel(storage: store)

        let sections = model.sections
        #expect(sections.map(\.title) == ["Body part", "Session", "Program", "Exercise"])
        #expect(sections.map(\.isOpen) == [true, false, false, false])
        #expect(sections[0].options.map(\.name) == ["Chest", "Back", "Shoulders", "Arms", "Legs", "Core"])
        #expect(sections[1].options.map(\.name) == ["Upper", "Full body"])
        #expect(sections[2].options.map(\.name) == ["Pillars"])
        #expect(sections[3].options.map(\.name) == ["Back Squat", "Barbell Row"])

        model.toggle("barbell-row", in: .exercise)
        model.toggle(.exercise)
        #expect(model.sections[3].title == "Exercise (1)")
        #expect(model.sections[3].isOpen)
        #expect(model.sections[3].options.map(\.isPicked) == [false, true])
    }

    /// Done on a Monday, then paused that evening and resumed later: the pause moved what was still to come, never
    /// the session already done (the review of segment 8).
    @Test func aSessionDoneOnTheDayOfAPauseIsNotMoved() throws {
        try start("pillars", on: "2026-08-16")
        try done(Self.heavyPull, week: 1, on: "2026-08-17")
        try store.pauseRun(on: try #require(Day(iso: "2026-08-17")))
        try store.resumeRun(on: try #require(Day(iso: "2026-08-19")))

        #expect(try rows(HistoryModel(storage: store)).map(\.isMoved) == [false])
    }

    /// A card's block is the one of the day it was done: a session left from week 5 and done in week 6 goes under
    /// Strength, never back under Hypertrophy between two Strength cards.
    @Test func aSessionDoneInALaterBlockGoesUnderIt() throws {
        try start("pillars", on: "2026-08-16")
        try done(Self.power, week: 6, on: "2026-09-20")
        try done(Self.heavyPull, week: 5, on: "2026-09-21")
        try done(Self.runAndHips, week: 6, on: "2026-09-22")

        let cards = try #require(try groups(HistoryModel(storage: store)).first).cards
        #expect(cards.map(\.label) == ["Strength · Sep 20"])
        #expect(cards.map(\.rows.count) == [3])
    }

    /// Two runs of one program started on one day are two groups.
    @Test func twoRunsOfOneProgramOnOneDayAreTwoGroups() throws {
        try start("pillars", on: "2026-08-16")
        try done(Self.power, week: 1, on: "2026-08-16")
        try start("pillars", on: "2026-08-16")
        try done(Self.heavyPull, week: 1, on: "2026-08-17")

        let groups = try groups(HistoryModel(storage: store))
        #expect(groups.map(\.count) == ["1 session", "1 session"])
        #expect(Set(groups.map(\.id)).count == 2)
    }

    /// A change to storage is read when History is next shown, not at each write while it is open under Home.
    @Test func aChangeIsReadWhenHistoryIsNextShown() throws {
        try start("pillars", on: "2026-08-16")
        try done(Self.power, week: 1, on: "2026-08-16")
        let model = HistoryModel(storage: store)
        try done(Self.heavyPull, week: 1, on: "2026-08-17")

        model.storageChanged()
        #expect(try rows(model).count == 1)
        model.appear()
        #expect(try rows(model).count == 2)
        model.appear()
        #expect(try rows(model).count == 2)
    }
}
