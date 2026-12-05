import Core
import Foundation
import ScreenModels
import Store
import TestSupport
import Testing
import Training

/// The Program review's frames (design/export/app/review.dc.html; plan 2026-12-03-program-review): every number is
/// the Program summary's, worded here, weights through `Measures`. The run is the sample Pillars from Monday
/// 2026-08-03, eleven weeks of five sessions, seen on the day of its last session, Saturday 2026-10-17.
struct ProgramReviewTests: SummaryTesting {
    let fixture: LiveFixture

    init() throws {
        fixture = try LiveFixture()
        try fixture.store.startRun(of: "pillars", on: try #require(Day(iso: "2026-08-03")))
        fixture.today.iso = "2026-10-17"
    }

    // MARK: - The frames

    /// Frame 1, then You showed up, Stronger, Personal records, The extra work, then That was Pillars.
    @Test func everyFrameShowsForARunWithSomethingInEach() throws {
        try doRun(
            but: [(4, 3), (6, 3)],
            sets: [
                "1 lower-strength-squat": ["back-squat": [1: lift(245, 5)]],
                "11 lower-strength-squat": ["back-squat": [1: lift(295, 5)]],
            ])

        let review = try self.review()

        #expect(review.title == "Pillars · program review")
        #expect(review.frames.map(\.id) == ["program", "showedUp", "stronger", "records", "extraWork", "end"])
        #expect(review.frames.last == .end(eyebrow: "That was Pillars"))
    }

    /// The program's name, its weeks and dates, one bar a block as wide as its weeks.
    @Test func theFirstFrameIsTheProgram() throws {
        try doRun(but: [])

        guard case .program(let opening) = try review().frames.first else {
            Issue.record("No first frame")
            return
        }

        #expect(opening.name == "Pillars")
        #expect(opening.line == "11 weeks · Aug 3 – Oct 18")
        #expect(
            opening.blocks == [
                ProgramReview.Block(name: "Hypertrophy", weeks: 5, reached: 5),
                ProgramReview.Block(name: "Strength", weeks: 4, reached: 4),
                ProgramReview.Block(name: "Peak", weeks: 2, reached: 2),
            ])
    }

    /// Sessions done of planned, Adherence, Best streak in sessions, Missed and the weekday missed most.
    @Test func youShowedUpIsTheRunsSessions() throws {
        // The 19th and the 29th of the 55 missed, both Run + Hips on a Friday: 18, 9 and 26 in a row.
        try doRun(but: [(4, 3), (6, 3)])

        let story = try story(.showedUp)

        #expect(story.eyebrow == "You showed up")
        #expect(story.hero == "53")
        #expect(story.unit == "/55")
        #expect(story.line == "sessions done")
        #expect(
            story.rows == [
                row("Adherence", "", "96%"),
                row("Best streak", "sessions", "26"),
                row("Missed", "mostly Fridays", "2"),
            ])
    }

    /// With none missed more than once, Missed has no weekday.
    @Test func missedHasNoWeekdayWithNoneMissedTwice() throws {
        try doRun(but: [(4, 3)])

        #expect(try story(.showedUp).rows.last == row("Missed", "", "1"))
    }

    /// The biggest gain large; the next main lifts start → end, a gain in moss, a loss in grey.
    @Test func strongerIsTheBiggestGainThenTheNextLifts() throws {
        try doRun(
            but: [],
            sets: [
                "1 lower-strength-squat": ["back-squat": [1: lift(245, 5)]],
                "1 upper-strength-heavy-pull": ["weighted-pull-up": [1: lift(35, 5)]],
                "11 lower-strength-squat": ["back-squat": [1: lift(295, 5)]],
                "11 upper-strength-heavy-pull": ["weighted-pull-up": [1: lift(30, 5)]],
            ])

        let story = try story(.stronger)

        #expect(story.eyebrow == "Stronger")
        #expect(story.hero == "+50")
        #expect(story.unit == " lb")
        #expect(story.line == "Back Squat, 245 → 295. Your biggest jump.")
        #expect(story.rows == [ProgramReview.Row(name: "Weighted Pull-up", detail: "35 → 30", value: "−5", ink: .grey)])
    }

    /// No main lift gained: no Stronger frame, and its bar goes with it (NEEDS BEN 3).
    @Test func withNoGainThereIsNoStrongerFrame() throws {
        try doRun(
            but: [],
            sets: [
                "1 lower-strength-squat": ["back-squat": [1: lift(245, 5)]],
                "11 lower-strength-squat": ["back-squat": [1: lift(245, 5)]],
            ])

        #expect(try review().frames.map(\.id) == ["program", "showedUp", "extraWork", "end"])
    }

    /// The count large; the first three PRs across both lists, est. 1RMs first, the rest behind "and N more".
    @Test func personalRecordsShowThreeThenTheRest() throws {
        try doRun(
            but: [],
            sets: [
                "1 lower-strength-squat": ["back-squat": [1: lift(200, 5)]],
                "1 upper-strength-heavy-pull": [
                    "weighted-pull-up": [1: lift(40, 5)], "barbell-row": [1: lift(150, 8)],
                    "overhead-press": [1: lift(150, 5)],
                ],
                "2 lower-strength-squat": ["back-squat": [1: lift(210, 5)]],
                "2 upper-strength-heavy-pull": [
                    "weighted-pull-up": [1: lift(50, 5)], "barbell-row": [1: lift(160, 8)],
                    "overhead-press": [1: lift(160, 5)],
                ],
            ])

        let story = try story(.records)

        #expect(story.eyebrow == "Personal records")
        #expect(story.hero == "4")
        #expect(story.line == "PRs this program")
        // Est. 1RMs, the largest rise first: Barbell Row 190 → 203, Back Squat 233 → 245, Overhead Press 175 →
        // 187, Weighted Pull-up 47 → 58.
        #expect(
            story.rows == [
                row("Barbell Row", "Est. 1RM", "203"),
                row("Back Squat", "Est. 1RM", "245"),
                row("Overhead Press", "Est. 1RM", "187"),
            ])
        #expect(story.more == [row("Weighted Pull-up", "Est. 1RM", "58")])
    }

    /// The first rows run across both lists: the est. 1RMs, then the rep records.
    @Test func personalRecordsRunFromEstimatedMaxesToRepRecords() throws {
        try doRun(
            but: [],
            sets: [
                "1 lower-strength-squat": ["back-squat": [1: lift(200, 5)]],
                "1 upper-strength-heavy-pull": ["overhead-press": [1: lift(150, 5)]],
                "2 lower-strength-squat": ["back-squat": [1: lift(210, 5)]],
                // Heavier for 1 than any set before, not a higher est. 1RM (165 against 175).
                "2 upper-strength-heavy-pull": ["overhead-press": [1: lift(155, 2)]],
            ])

        let story = try story(.records)

        #expect(story.rows == [row("Back Squat", "Est. 1RM", "245"), row("Overhead Press", "1 rep", "155")])
        #expect(story.more.isEmpty)
    }

    /// A rep record typed in kilograms reads as typed, as on the summary it comes from (issue 262, 4): 70.25 kg,
    /// never its pounds back to one decimal, 70.3.
    @Test func aRepRecordTypedInKilogramsReadsAsTyped() throws {
        let typed = SetValues(pounds: 70.25 / 0.453_592_37, reps: 2, kilograms: 70.25)
        try doRun(
            but: [],
            sets: [
                "1 lower-strength-squat": ["back-squat": [1: lift(200, 5)]],
                "1 upper-strength-heavy-pull": ["overhead-press": [1: lift(150, 5)]],
                "2 lower-strength-squat": ["back-squat": [1: lift(210, 5)]],
                "2 upper-strength-heavy-pull": ["overhead-press": [1: typed]],
            ])
        try fixture.store.setWeightUnit(.kilograms)

        #expect(try story(.records).rows.last == row("Overhead Press", "1 rep", "70.25"))
    }

    /// One PR: "PR this program", nothing behind.
    @Test func onePersonalRecordIsSaidOnce() throws {
        try doRun(
            but: [],
            sets: [
                "1 lower-strength-squat": ["back-squat": [1: lift(200, 5)]],
                "2 lower-strength-squat": ["back-squat": [1: lift(210, 5)]],
            ])

        let story = try story(.records)

        #expect(story.hero == "1")
        #expect(story.line == "PR this program")
        #expect(story.more.isEmpty)
    }

    /// Protocols met in 75%+ of the sessions that held them, of every protocol; each done of held, met in moss.
    @Test func theExtraWorkCountsTheProtocolsMet() throws {
        let jumpRope = ProtocolTick(.warmUp, "Jump Rope")
        try doRun(but: [], ticked: [jumpRope])

        let story = try story(.extraWork)

        #expect(story.eyebrow == "The extra work")
        #expect(story.hero == "1")
        #expect(story.unit == " of \(story.rows.count)")
        #expect(story.line == "protocols done in 75%+ of sessions")
        let jumpRopeRow = try #require(story.rows.first)
        #expect([jumpRopeRow.name, jumpRopeRow.detail] == ["Jump Rope", "Pre"])
        #expect(jumpRopeRow.ink == .moss)
        let counts = jumpRopeRow.value.split(separator: "/")
        #expect(counts.count == 2 && counts[0] == counts[1])
        #expect(story.rows.last?.detail == "Post")
        #expect(story.rows.dropFirst().allSatisfy { $0.ink == .grey })
    }

    // MARK: - The model

    /// Taps move a frame at a time, never past either end; "and N more" opens the rest and is not a tap between
    /// frames.
    @Test func tapsMoveOneFrameAndStopAtEitherEnd() throws {
        try doRun(but: [])
        let model = try reviewModel()

        model.previous()
        #expect(model.frame == 0)
        for _ in 0..<10 { model.next() }
        #expect(model.frame == model.frameCount - 1)
        #expect(model.isOnLastFrame)
        model.previous()
        #expect(model.frame == model.frameCount - 2)
        #expect(!model.isOnLastFrame)

        model.openRecords()
        #expect(model.recordsOpen)
        #expect(model.frame == model.frameCount - 2)
    }

    /// A history read that fails is the review's failure: never an empty review.
    @Test func aHistoryReadThatFailsIsAFailure() throws {
        try doRun(but: [])
        let id = try lastWorkout()
        let storage = FailingStorage(fixture.store)
        let home = home(storage)
        storage.failsHistoryRead = true

        let model = try #require(home.programs.review(after: id, recovery: nil))

        guard case .failed = model.page else {
            Issue.record("Not a failure: \(model.page)")
            return
        }
        #expect(model.frameCount == 0)
    }

    /// A units read that fails is the review's failure too: its weights cannot be worded.
    @Test func aUnitsReadThatFailsIsAFailure() throws {
        try doRun(but: [])
        let id = try lastWorkout()
        let storage = FailingStorage(fixture.store)
        let home = home(storage)
        storage.failsUnitsRead = true

        let model = try #require(home.programs.review(after: id, recovery: nil))

        guard case .failed = model.page else {
            Issue.record("Not a failure: \(model.page)")
            return
        }
    }

    /// The weeks are the run's, pauses included, not the program's: a week paused makes twelve.
    @Test func theFirstFramesWeeksAreTheRunsWithItsPauses() throws {
        try fixture.store.pauseRun(on: try #require(Day(iso: "2026-08-05")))
        try fixture.store.resumeRun(on: try #require(Day(iso: "2026-08-12")))
        fixture.today.iso = "2026-10-24"
        try doRun(but: [])

        guard case .program(let opening) = try review().frames.first else {
            Issue.record("No first frame")
            return
        }

        #expect(opening.line == "12 weeks · Aug 3 – Oct 25")
    }
}

// MARK: - In kilograms

extension ProgramReviewTests {
    /// Weights go through the Weight setting.
    @Test func strongerIsInTheWeightSetting() throws {
        try fixture.store.setWeightUnit(.kilograms)
        try doRun(
            but: [],
            sets: [
                "1 lower-strength-squat": ["back-squat": [1: lift(245, 5)]],
                "11 lower-strength-squat": ["back-squat": [1: lift(295, 5)]],
            ])

        let story = try story(.stronger)

        #expect(story.hero == "+22.7")
        #expect(story.unit == " kg")
        #expect(story.line == "Back Squat, 111.1 → 133.8. Your biggest jump.")
    }

    @Test func theHeroCountsUpInWholeNumbersToItself() throws {
        try fixture.store.setWeightUnit(.kilograms)
        try doRun(
            but: [],
            sets: [
                "1 lower-strength-squat": ["back-squat": [1: lift(245, 5)]],
                "11 lower-strength-squat": ["back-squat": [1: lift(295, 5)]],
            ])

        let story = try story(.stronger)

        #expect(story.hero(counted: 0) == "+0")
        #expect(story.hero(counted: 0.5) == "+11")
        #expect(story.hero(counted: 0.99) == "+22")
        #expect(story.hero(counted: 1) == "+22.7")
    }

    /// Lifts typed in kilograms read as typed (issue 262, 4): 100 → 112.25 kg is "+12.25", counted up to it, never
    /// its pounds back to one decimal ("+12.3").
    @Test func strongerReadsKilogramsAsTyped() throws {
        let typed = { (kilograms: Double) in SetValues(pounds: kilograms / 0.453_592_37, reps: 5, kilograms: kilograms)
        }
        try fixture.store.setWeightUnit(.kilograms)
        try doRun(
            but: [],
            sets: [
                "1 lower-strength-squat": ["back-squat": [1: typed(100)]],
                "1 upper-strength-heavy-pull": ["weighted-pull-up": [1: typed(15)]],
                "11 lower-strength-squat": ["back-squat": [1: typed(112.25)]],
                "11 upper-strength-heavy-pull": ["weighted-pull-up": [1: typed(16.25)]],
            ])

        let story = try story(.stronger)

        #expect(story.hero == "+12.25")
        #expect(story.hero(counted: 1) == "+12.25")
        #expect(story.line == "Back Squat, 100 → 112.25. Your biggest jump.")
        #expect(
            story.rows == [
                ProgramReview.Row(name: "Weighted Pull-up", detail: "15 → 16.25", value: "+1.25", ink: .moss)
            ])
    }
}

// MARK: -

extension ProgramReviewTests {
    private func row(_ name: String, _ detail: String, _ value: String) -> ProgramReview.Row {
        ProgramReview.Row(name: name, detail: detail, value: value, ink: .text)
    }

    /// Every session of every week done, in order, but `skipped` (week, place in the week), with `sets` logged in
    /// the sessions named ("1 lower-strength-squat": week 1's) and `ticked` in every one (a session that does not
    /// hold a protocol counts none of its ticks).
    private func doRun(
        but skipped: [(Int, Int)],
        sets: [String: [String: [Int: SetValues]]] = [:],
        ticked: Set<ProtocolTick> = []
    ) throws {
        let program = try Program.sample("pillars")
        for week in 1...program.weekCount {
            for (index, session) in program.sessionsInOrder.enumerated()
            where !skipped.contains(where: { $0 == (week, index) }) {
                try done(week: week, session: session.id, sets: sets["\(week) \(session.id)"] ?? [:], ticked: ticked)
            }
        }
    }

    /// The last workout finished.
    private func lastWorkout() throws -> UUID {
        let workout = try fixture.store.history().runs.last?.workouts.last
        return try #require(workout?.id)
    }

    private func reviewModel() throws -> ProgramReviewModel {
        try #require(home().programs.review(after: lastWorkout(), recovery: nil))
    }

    private func review() throws -> ProgramReview {
        guard case .loaded(let review) = try reviewModel().page else { throw NoReview() }
        return review
    }

    private func story(_ kind: ProgramReview.StoryKind) throws -> ProgramReview.Story {
        for case .story(let story) in try review().frames where story.kind == kind { return story }
        throw NoReview()
    }

    fileprivate struct NoReview: Error {}
}
