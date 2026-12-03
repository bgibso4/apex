import Core
import Foundation
import ScreenModels
import TestSupport
import Testing
import Training

/// Where a run stands on a day. The run is the overview demo's: Pillars, eleven weeks from Monday 2026-08-03, seen
/// on Thursday 2026-08-20 (`design/export/app/program.dc.html`).
struct RunProgressTests {
    @Test func onADayOfTheRunTheWeeksBehindAreDoneAndTheOneItIsInIsCurrent() throws {
        let progress = try RunProgress.pillars()

        #expect(progress.week == 3)
        #expect(progress.block == 0)
        #expect(
            (1...11).map(progress.fill(ofWeek:)) == [.done, .done, .current] + Array(repeating: .upcoming, count: 8))
    }

    /// Review focus: a run before its first day. Nothing has begun, so nothing is behind it and no week is current.
    @Test func beforeTheRunsFirstDayEveryWeekIsAhead() throws {
        let progress = try RunProgress.pillars(on: "2026-08-02")

        #expect(progress.week == nil)
        #expect(progress.block == nil)
        #expect((1...11).map(progress.fill(ofWeek:)).allSatisfy { $0 == .upcoming })
        #expect((0...2).map(progress.line(ofBlock:)) == ["Starts Aug 3", "Starts Sep 7", "Starts Oct 5"])
    }

    /// Review focus: a run past its last week is still the run the app is on, until another starts.
    @Test func pastTheRunsLastWeekEveryWeekIsBehind() throws {
        let progress = try RunProgress.pillars(on: "2026-10-19")

        #expect(progress.week == nil)
        #expect(progress.block == nil)
        #expect((1...11).map(progress.fill(ofWeek:)).allSatisfy { $0 == .done })
        #expect((0...2).map(progress.line(ofBlock:)) == ["Ended Sep 6", "Ended Oct 4", "Ended Oct 18"])
    }

    /// Past its last week a run is finished, though it is still the run the app is on. Not before its first day,
    /// and not while paused: a paused run stays in the week it was paused in, whatever the day.
    @Test func aRunIsFinishedOnlyPastItsLastWeek() throws {
        #expect(try RunProgress.pillars().isFinished == false)
        #expect(try RunProgress.pillars(on: "2026-08-02").isFinished == false)
        #expect(try RunProgress.pillars(on: "2026-10-18").isFinished == false)
        #expect(try RunProgress.pillars(on: "2026-10-19").isFinished)
        #expect(try RunProgress.pillars(on: "2026-12-01", pauses: [("2026-10-14", nil)]).isFinished == false)
    }

    @Test func aBlockSaysWhereItStands() throws {
        let inWeekThree = try RunProgress.pillars()
        let asStrengthOpens = try RunProgress.pillars(on: "2026-09-07")
        let onTheLastDay = try RunProgress.pillars(on: "2026-10-18")

        #expect((0...2).map(inWeekThree.line(ofBlock:)) == ["Week 3 of 5", "Starts Sep 7", "Starts Oct 5"])
        #expect((0...2).map(asStrengthOpens.line(ofBlock:)) == ["Ended Sep 6", "Week 1 of 4", "Starts Oct 5"])
        #expect(onTheLastDay.line(ofBlock: 2) == "Week 2 of 2")
    }

    @Test func aBlockRunsFromItsFirstWeeksFirstDayToItsLastWeeksLast() throws {
        let days = try #require(try RunProgress.pillars().days(ofBlock: 1))

        #expect(days.lowerBound.iso == "2026-09-07")
        #expect(days.upperBound.iso == "2026-10-04")
    }

    /// A session planned on a day behind today has nothing logged on it: nothing records a session yet. Today's
    /// and one ahead are still to come.
    @Test func aPlannedDayBehindTodayIsNotLogged() throws {
        let progress = try RunProgress.pillars()
        let today = try #require(Day(iso: "2026-08-20"))

        #expect(progress.isNotLogged(plannedOn: today.adding(days: -2)))
        #expect(!progress.isNotLogged(plannedOn: today))
        #expect(!progress.isNotLogged(plannedOn: today.adding(days: 1)))
    }

    /// Program complete's Adherence: every session done of those the run dated, up to its last day (segment 7's
    /// plan, rule taken 7). Six weeks of eleven all done is six elevenths, 55%; none done is 0%; none due is nil.
    @Test func adherenceIsSessionsDoneOfThoseDated() throws {
        let progress = try RunProgress.pillars(on: "2026-10-19", done: try Self.allOf(weeks: 1...6))
        let last = try #require(Day(iso: "2026-10-18"))

        #expect(progress.adherencePercent(endingOn: last) == 55)
        #expect(try RunProgress.pillars(on: "2026-10-19").adherencePercent(endingOn: last) == 0)
        #expect(
            try RunProgress.pillars(on: "2026-10-19").adherencePercent(endingOn: try #require(Day(iso: "2026-08-02")))
                == nil)
    }

    /// Best streak: the most weeks in a row with every session done. A week missing one breaks it.
    @Test func bestStreakIsTheLongestRunOfFullWeeks() throws {
        let sessions = try Program.sample("pillars").sessionsInOrder.count
        let done = try Self.allOf(weeks: 1...2) + (1..<sessions).map { (week: 3, index: $0) } + Self.allOf(weeks: 4...8)
        let progress = try RunProgress.pillars(on: "2026-10-19", done: done)
        let last = try #require(Day(iso: "2026-10-18"))

        #expect(progress.bestStreak(endingOn: last) == 5)
        #expect(try RunProgress.pillars(on: "2026-10-19").bestStreak(endingOn: last) == 0)
    }

    /// Every session of weeks `weeks`, as `RunProgress.pillars(done:)` takes them.
    private static func allOf(weeks: ClosedRange<Int>) throws -> [(week: Int, index: Int)] {
        let sessions = try Program.sample("pillars").sessionsInOrder.count
        return weeks.flatMap { week in (0..<sessions).map { (week: week, index: $0) } }
    }
}

extension RunProgress {
    /// The overview demo's run of the sample Pillars, seen on `iso`. `pauses` are the days it was paused and
    /// resumed (nil: not yet). `done` are the sessions a finished workout did, each its week and its place in that
    /// week from 0, done at noon on the day the run started (the day a workout was done on does not make it done).
    static func pillars(
        on iso: String = "2026-08-20", pauses: [(String, String?)] = [], done: [(week: Int, index: Int)] = []
    ) throws -> RunProgress {
        let program = try Program.sample("pillars")
        let start = try #require(ISO8601DateFormatter().date(from: "2026-08-03T12:00:00Z"))
        let workouts = done.map { week, index in
            WorkoutRecord(
                week: week,
                sessionID: program.sessionsInOrder[index].id,
                startedAt: start,
                zone: .gmt,
                finishedAt: start.addingTimeInterval(3600),
                id: UUID()
            )
        }
        return RunProgress(
            run: ProgramRun(
                programID: "pillars",
                startedOn: try #require(Day(iso: "2026-08-03")),
                pauses: try pauses.map { paused, resumed in
                    ProgramPause(
                        pausedOn: try #require(Day(iso: paused)),
                        resumedOn: try resumed.map { try #require(Day(iso: $0)) })
                }
            ),
            of: program,
            on: try #require(Day(iso: iso)),
            workouts: workouts
        )
    }
}
