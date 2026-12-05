import Core
import Foundation
import ScreenModels
import Store
import TestSupport
import Testing
import Training

/// "Replay the story" (decisions 2026-12-04-past-programs): a summary's Tonal button opens the Program review over
/// the app as a replay, with no View program summary at its foot, and its ✕ goes back to the summary it came from. A
/// run ended early gets a story too: frame 1 says "Ended in week N" in grey, its weeks and dates, and the bar filled
/// to where it stopped (h-story-ended-early).
struct ProgramReviewReplayTests: SummaryTesting {
    let fixture: LiveFixture

    init() throws {
        fixture = try LiveFixture()
    }

    private struct Unexpected: Error {}

    private func day(_ iso: String) throws -> Day { try #require(Day(iso: iso)) }

    /// Pillars from Monday Aug 3, two sessions done, ended on Thursday Aug 20, in its third week.
    private func endedEarly() throws {
        try fixture.store.startRun(of: "pillars", on: try day("2026-08-03"))
        try done(week: 1, session: "lower-strength-squat")
        try done(week: 1, session: "upper-strength-heavy-pull")
        try fixture.store.endRun(on: try day("2026-08-20"))
    }

    /// The story of the summary Home opens: that of the run that ended last, as a replay.
    private func replayed(on home: HomeModel) throws -> ProgramReview.Opening {
        home.openSummary()
        guard case .summary(let summary)? = home.path.last else { throw Unexpected() }
        let review = home.programs.review(replaying: summary)
        guard case .loaded(let page) = review.page, case .program(let opening)? = page.frames.first else {
            throw Unexpected()
        }
        return opening
    }

    // MARK: - The way in and out

    /// Replay on a past run's summary, on Progress's path: the review opens over the app as a replay, with no View
    /// program summary; its ✕ closes it alone, the summary still where it was on Progress.
    @Test func aReplayFromProgressClosesBackOnTheSummary() throws {
        try fixture.store.startRun(of: "summit", on: try day("2025-09-07"))
        try fixture.store.endRun(on: try day("2025-11-20"))
        let app = try fixture.app()
        app.selectedTab = .progress
        app.progress.appear()
        app.progress.openLatestProgram()
        guard case .summary(let summary)? = app.progress.path.last else { throw Unexpected() }

        summary.replay()

        let review = try #require(app.review)
        #expect(review.opened == .replay)
        #expect(!review.hasSummaryButton)
        #expect(review.frameCount > 0)

        review.close()

        #expect(app.review == nil)
        #expect(app.selectedTab == .progress)
        #expect(app.progress.path == [.summary(summary)])
    }

    /// Replay on Home's summary of the run that ended: ✕ leaves Home's path as it was.
    @Test func aReplayFromHomeClosesBackOnTheSummary() throws {
        let app = try fixture.app()
        try fixture.store.endRun(on: try day("2026-08-20"))
        app.home.refresh()
        app.home.openSummary()
        let path = app.home.path
        guard case .summary(let summary)? = path.last else { throw Unexpected() }

        summary.replay()
        try #require(app.review).close()

        #expect(app.review == nil)
        #expect(app.selectedTab == .home)
        #expect(app.home.path == path)
    }

    // MARK: - Frame 1 of a run ended early

    /// "Ended in week 3" in grey, "3 weeks · Aug 3 – Aug 20" without the summary's " · Ended", and the bar moss
    /// through week 3: three of Hypertrophy's five weeks, none of the rest.
    @Test func aRunEndedEarlyOpensOnTheWeekItEndedIn() throws {
        try endedEarly()

        let opening = try replayed(on: home())

        #expect(opening.eyebrow == "Ended in week 3")
        #expect(opening.endedEarly)
        #expect(opening.name == "Pillars")
        #expect(opening.line == "3 weeks · Aug 3 – Aug 20")
        #expect(
            opening.blocks == [
                ProgramReview.Block(name: "Hypertrophy", weeks: 5, reached: 3),
                ProgramReview.Block(name: "Strength", weeks: 4, reached: 0),
                ProgramReview.Block(name: "Peak", weeks: 2, reached: 0),
            ])
    }

    /// The bar is moss through the week the run ended in, and no further: in its first week, in Hypertrophy's last
    /// (week 5) and in Strength's first (week 6). Each a Wednesday, in that week whichever day the week opens on.
    @Test(arguments: [
        ("2026-08-05", 1, [1, 0, 0]),
        ("2026-09-02", 5, [5, 0, 0]),
        ("2026-09-09", 6, [5, 1, 0]),
    ])
    func theBarIsMossThroughTheWeekItEndedIn(ended: String, week: Int, reached: [Int]) throws {
        try fixture.store.startRun(of: "pillars", on: try day("2026-08-03"))
        try done(week: 1, session: "lower-strength-squat")
        try fixture.store.endRun(on: try day(ended))

        let opening = try replayed(on: home())

        #expect(opening.eyebrow == "Ended in week \(week)")
        #expect(opening.blocks.map(\.reached) == reached)
    }

    /// The summary's date line and the story read the one rule: ended before the run's last day is ended early.
    @Test func theSummaryAndTheStoryAgreeOnEndedEarly() throws {
        try endedEarly()
        let home = home()

        let page = try summary(on: home)

        #expect(page.top.dates == "Aug 3 – Aug 20 · Ended")
        #expect(page.endedInWeek == 3)
    }

    /// A run ended on its last day ran in full: "Program complete", every block's bar moss to its end.
    @Test func aRunEndedOnItsLastDayIsComplete() throws {
        try fixture.store.startRun(of: "pillars", on: try day("2026-08-03"))
        try done(week: 1, session: "lower-strength-squat")
        try fixture.store.endRun(on: try day("2026-10-18"))
        fixture.today.iso = "2026-10-19"

        let opening = try replayed(on: home())

        #expect(opening.eyebrow == "Program complete")
        #expect(!opening.endedEarly)
        #expect(opening.line == "11 weeks · Aug 3 – Oct 18")
        #expect(opening.blocks.map(\.reached) == [5, 4, 2])
    }
}
