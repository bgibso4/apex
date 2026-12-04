import Core
import Foundation
import ScreenModels
import TestSupport
import Testing
import Training

/// What the Program review asks of a run (plan 2026-12-03-program-review): whether a workout did the run's last
/// session, so its Done opens the review (3c, NEEDS BEN 1), and the longest run of sessions done in a row (the
/// review's Best streak, NEEDS BEN 2). The run is the sample Pillars from Monday 2026-08-03, five sessions a week.
struct RunProgressReviewTests {
    // MARK: - The last session

    /// The last session done on its day, everything before it done: its Done opens the review.
    @Test func theLastSessionDoneOnItsDayIsTheLast() throws {
        let last = try Self.lastSession()
        var run = try Self.Run(on: last.day)
        try run.doAll(but: [])

        #expect(try run.progress().didLastSession(run.id(of: last.week, last.index)))
    }

    /// Any other session is not: the one before the last, done with the last still ahead.
    @Test func aSessionWithOneStillAheadIsNotTheLast() throws {
        let last = try Self.lastSession()
        let before = try Self.session(week: last.week, index: last.index - 1)
        var run = try Self.Run(on: before.day)
        try run.doAll(but: [last])

        #expect(try run.progress().didLastSession(run.id(of: before.week, before.index)) == false)
    }

    /// Done before its planned day, with nothing left between: still the last (NEEDS BEN 1).
    @Test func theLastSessionDoneEarlyIsTheLast() throws {
        let last = try Self.lastSession()
        let before = try Self.session(week: last.week, index: last.index - 1)
        var run = try Self.Run(on: before.day)
        try run.doAll(but: [])

        #expect(try run.progress().didLastSession(run.id(of: last.week, last.index)))
    }

    /// Done early while the session dated before it is still undone and ahead: not the last; that one is.
    @Test func doneEarlyWithAnotherStillAheadIsNotTheLastButThatOneIs() throws {
        let last = try Self.lastSession()
        let before = try Self.session(week: last.week, index: last.index - 1)
        let earlier = try Self.session(week: last.week, index: last.index - 2)
        var run = try Self.Run(on: earlier.day)
        try run.doAll(but: [before])

        #expect(try run.progress().didLastSession(run.id(of: last.week, last.index)) == false)

        run.today = before.day
        try run.done(before.week, before.index)
        #expect(try run.progress().didLastSession(run.id(of: before.week, before.index)))
    }

    /// Done late, the day after its own, a session before it missed: still the last.
    @Test func theLastSessionDoneLateAfterAMissedOneIsTheLast() throws {
        let last = try Self.lastSession()
        let missed = try Self.session(week: 5, index: 2)
        var run = try Self.Run(on: last.day.adding(days: 1))
        try run.doAll(but: [missed])

        #expect(try run.progress().didLastSession(run.id(of: last.week, last.index)))
    }

    /// A missed session caught up after the run's end is not the last session: the review was the last one's.
    @Test func aMissedSessionCaughtUpAfterTheEndIsNotTheLast() throws {
        let last = try Self.lastSession()
        let missed = try Self.session(week: 5, index: 2)
        var run = try Self.Run(on: last.day.adding(days: 2))
        try run.doAll(but: [])
        run.workouts.removeAll { $0.place == SessionPlace(week: missed.week, sessionID: missed.id) }
        try run.done(missed.week, missed.index)

        #expect(try run.progress().didLastSession(run.id(of: missed.week, missed.index)) == false)
    }

    /// A workout after the last session, of a session already done, is not the last: the review opened once.
    @Test func anExtraWorkoutAfterTheLastSessionIsNotTheLast() throws {
        let last = try Self.lastSession()
        var run = try Self.Run(on: last.day)
        try run.doAll(but: [])
        try run.done(last.week, last.index)

        #expect(try run.progress().didLastSession(try #require(run.workouts.last?.id)) == false)
    }

    /// A workout that is not the run's is not its last session.
    @Test func aWorkoutTheRunDoesNotHoldIsNotTheLast() throws {
        let last = try Self.lastSession()
        var run = try Self.Run(on: last.day)
        try run.doAll(but: [])

        #expect(try run.progress().didLastSession(UUID()) == false)
    }

    /// Two sessions on the run's last day, both done late: the first is not the last, the second is (the review
    /// opens once).
    @Test func twoSessionsOnTheLastDayDoneLateOpenOnlyAtTheSecond() throws {
        let program = Program(
            id: "two",
            name: "Two",
            goal: "Strength",
            level: "Advanced",
            line: "Two on a Saturday.",
            blocks: [.init("Only", weeks: 1)],
            weekStart: .sunday,
            sessions: [Program.Session("Morning", on: .saturday), Program.Session("Evening", on: .saturday)],
            mainLifts: []
        )
        let run = ProgramRun(programID: "two", startedOn: try #require(Day(iso: "2026-08-02")))
        let sunday = try #require(Day(iso: "2026-08-09"))
        let morning = Self.workout(of: "morning", startingAt: 0)
        let evening = Self.workout(of: "evening", startingAt: 3_600)

        let afterMorning = RunProgress(run: run, of: program, on: sunday, workouts: [morning])
        let afterEvening = RunProgress(run: run, of: program, on: sunday, workouts: [morning, evening])

        #expect(afterMorning.didLastSession(try #require(morning.id)) == false)
        #expect(afterEvening.didLastSession(try #require(evening.id)))
    }

    /// A run paused before its end has sessions with no day: what it did before the pause is not its last session.
    @Test func aPausedRunsSessionIsNotTheLast() throws {
        let last = try Self.lastSession()
        let before = try Self.session(week: 5, index: 2)
        var run = try Self.Run(on: before.day)
        try run.done(before.week, before.index)
        let paused = ProgramRun(
            programID: "pillars", startedOn: try Self.run().startedOn, pauses: [ProgramPause(pausedOn: before.day)])
        let progress = RunProgress(run: paused, of: try Program.sample("pillars"), on: last.day, workouts: run.workouts)

        #expect(progress.didLastSession(try run.id(of: before.week, before.index)) == false)
    }

    // MARK: - Best streak in sessions

    /// Every session due done: the streak is every one of them.
    @Test func theStreakOfARunWithNoneMissedIsEverySession() throws {
        let last = try Self.lastSession()
        var run = try Self.Run(on: last.day)
        try run.doAll(but: [])

        #expect(try run.progress().bestSessionStreak(endingOn: last.day) == 55)
    }

    /// A missed session breaks it: the longest run of done ones on either side.
    @Test func aMissedSessionBreaksTheStreak() throws {
        let last = try Self.lastSession()
        var run = try Self.Run(on: last.day)
        // The 13th and the 50th of the 55 missed: 12 before, 36 between, 5 after.
        try run.doAll(but: [Self.session(week: 3, index: 2), Self.session(week: 10, index: 4)])

        #expect(try run.progress().bestSessionStreak(endingOn: last.day) == 36)
    }

    /// A session not yet due breaks nothing: mid-run the streak runs to today's.
    @Test func aSessionNotYetDueBreaksNothing() throws {
        let third = try Self.session(week: 1, index: 2)
        var run = try Self.Run(on: third.day)
        try run.done(1, 0)
        try run.done(1, 1)
        try run.done(1, 2)

        #expect(try run.progress().bestSessionStreak(endingOn: third.day) == 3)
    }

    // MARK: -

    /// A session of the run: its week, its place in the week, its id and its day.
    struct Session: Equatable {
        let week: Int
        let index: Int
        let id: String
        let day: Day
    }

    static func session(week: Int, index: Int) throws -> Session {
        let program = try Program.sample("pillars")
        let scheduled = try Self.run().sessions(inWeek: week, of: program)[index]
        return Session(week: week, index: index, id: scheduled.session.id, day: try #require(scheduled.day))
    }

    /// A finished workout of week 1's session `id`, an hour long from `start` seconds.
    static func workout(of id: String, startingAt start: TimeInterval) -> WorkoutRecord {
        WorkoutRecord(
            week: 1,
            sessionID: id,
            startedAt: Date(timeIntervalSince1970: start),
            zone: .gmt,
            finishedAt: Date(timeIntervalSince1970: start + 3_000),
            id: UUID()
        )
    }

    static func lastSession() throws -> Session {
        let program = try Program.sample("pillars")
        let index = try Self.run().sessions(inWeek: program.weekCount, of: program).count - 1
        return try session(week: program.weekCount, index: index)
    }

    static func run() throws -> ProgramRun {
        ProgramRun(programID: "pillars", startedOn: try #require(Day(iso: "2026-08-03")))
    }

    /// The run on `today`, with its finished workouts in the order they were done.
    struct Run {
        var today: Day
        var workouts: [WorkoutRecord] = []

        init(on today: Day) throws { self.today = today }

        /// Every session of every week done, in order, but `skipped`.
        mutating func doAll(but skipped: [Session]) throws {
            let program = try Program.sample("pillars")
            for week in 1...program.weekCount {
                for index in try RunProgressReviewTests.run().sessions(inWeek: week, of: program).indices
                where !skipped.contains(where: { $0.week == week && $0.index == index }) {
                    try done(week, index)
                }
            }
        }

        /// Session `index` of week `week` done by a new workout.
        mutating func done(_ week: Int, _ index: Int) throws {
            let session = try RunProgressReviewTests.session(week: week, index: index)
            let start = Date(timeIntervalSince1970: TimeInterval(workouts.count) * 3_600)
            workouts.append(
                WorkoutRecord(
                    week: week,
                    sessionID: session.id,
                    startedAt: start,
                    zone: .gmt,
                    finishedAt: start.addingTimeInterval(3_000),
                    id: UUID()
                ))
        }

        /// The workout that did session `index` of week `week` last.
        func id(of week: Int, _ index: Int) throws -> UUID {
            let session = try RunProgressReviewTests.session(week: week, index: index)
            let workout = workouts.last { $0.place == SessionPlace(week: week, sessionID: session.id) }
            return try #require(workout?.id)
        }

        func progress() throws -> RunProgress {
            RunProgress(
                run: try RunProgressReviewTests.run(), of: try Program.sample("pillars"), on: today, workouts: workouts)
        }
    }
}
