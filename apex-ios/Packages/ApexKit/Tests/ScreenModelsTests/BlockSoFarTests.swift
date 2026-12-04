import Core
import Foundation
import ScreenModels
import Store
import TestSupport
import Testing
import Training

/// The block sheet's So far, for a block the run has reached (design/export/app/program.dc.html, the Hypertrophy
/// sheet: "12 / 25" Sessions · "7.6" Avg RPE · "3" PRs, "Week 3 of 5" at the label's right; overview-decisions,
/// turn 12a), on the sample Pillars run from Monday 2026-08-03, seen on Thursday 2026-08-20, in its week 3.
struct BlockSoFarTests: SummaryTesting {
    let fixture: LiveFixture

    init() throws {
        fixture = try LiveFixture()
        try fixture.store.startRun(of: "pillars", on: try #require(Day(iso: "2026-08-03")))
        fixture.today.iso = "2026-08-20"
    }

    /// Sessions done of the block's; the mean of its workouts' average RPEs, as the Program summary takes it; its
    /// workouts' PRs, each judged against every workout before it. The week moves from The plan to So far.
    @Test func theBlockTheRunIsInSaysItsSessionsRPEAndPRs() throws {
        // 200 × 5 sets the first est. 1RM: no PR. 210 × 5 beats it: one.
        let squat = "lower-strength-squat"
        try done(
            week: 1,
            session: squat,
            sets: ["back-squat": try every("back-squat", week: 1, session: squat, lift(200, 5))],
            ratings: ["back-squat": 8]
        )
        try done(week: 1, session: "upper-strength-heavy-pull")
        try done(
            week: 2,
            session: squat,
            sets: ["back-squat": try every("back-squat", week: 2, session: squat, lift(210, 5))],
            ratings: ["back-squat": 7]
        )

        let plan = try block(0)

        #expect(plan.soFar?.note == "Week 3 of 5")
        #expect(plan.soFar?.stats == stats("3 / 25", "7.5", "1"))
        #expect(plan.note == nil)
    }

    /// Nothing rated says so as Workout complete does, and nothing done counts none.
    @Test func withNothingDoneItCountsNone() throws {
        let plan = try block(0)

        #expect(plan.soFar?.stats == stats("0 / 25", "—", "0"))
    }

    /// A block the run has passed shows its So far over the whole block, with the day it ended at the label's right
    /// (audit row 15: its sheet said nothing of how it went).
    @Test func aBlockBehindSaysItsWholeSessionsRPEAndPRs() throws {
        let squat = "lower-strength-squat"
        try done(
            week: 1,
            session: squat,
            sets: ["back-squat": try every("back-squat", week: 1, session: squat, lift(200, 5))],
            ratings: ["back-squat": 8]
        )
        try done(week: 1, session: "upper-strength-heavy-pull")
        try done(
            week: 2,
            session: squat,
            sets: ["back-squat": try every("back-squat", week: 2, session: squat, lift(210, 5))],
            ratings: ["back-squat": 7]
        )
        fixture.today.iso = "2026-09-10"

        let plan = try block(0)

        #expect(plan.soFar?.note == "Ended Sep 6")
        #expect(plan.soFar?.stats == stats("3 / 25", "7.5", "1"))
        #expect(plan.note == nil)
    }

    /// A block ahead has no So far: its plan says when it starts.
    @Test func aBlockAheadHasNone() throws {
        let plan = try block(1)

        #expect(plan.soFar == nil)
        #expect(plan.note == "Starts Sep 7")
    }

    /// Only the block's own weeks count: a run in Strength leaves Hypertrophy's ratings out, though a PR is still
    /// judged against them.
    @Test func onlyTheBlocksWeeksCount() throws {
        let squat = "lower-strength-squat"
        try done(
            week: 1,
            session: squat,
            sets: ["back-squat": try every("back-squat", week: 1, session: squat, lift(200, 5))],
            ratings: ["back-squat": 9]
        )
        try done(
            week: 6,
            session: squat,
            sets: ["back-squat": try every("back-squat", week: 6, session: squat, lift(220, 5))],
            ratings: ["back-squat": 7]
        )
        fixture.today.iso = "2026-09-10"

        let plan = try block(1)

        #expect(plan.soFar?.note == "Week 1 of 4")
        #expect(plan.soFar?.stats == stats("1 / 20", "7.0", "1"))
    }

    /// Only the run's own workouts count: an earlier run of the same program, in the same weeks, is left out.
    @Test func anEarlierRunIsLeftOut() throws {
        try done(week: 1, session: "lower-strength-squat", ratings: ["back-squat": 9])
        try fixture.store.startRun(of: "pillars", on: try #require(Day(iso: "2026-08-17")))

        let plan = try block(0)

        #expect(plan.soFar?.stats == stats("0 / 25", "—", "0"))
    }

    /// A read of the history that fails leaves So far out and the plan open: the plan is not made from it.
    @Test func aHistoryReadThatFailsLeavesThePlan() throws {
        let storage = FailingStorage(fixture.store)
        storage.failsHistoryRead = true

        let plan = try block(0, home(storage))

        #expect(plan.soFar == nil)
        #expect(plan.note == "Week 3 of 5")
        #expect(plan.rows.first?.label == "Weeks")
    }

    private func stats(_ sessions: String, _ rpe: String, _ records: String) -> [Stat] {
        [
            Stat(value: sessions, label: "Sessions"), Stat(value: rpe, label: "Avg RPE"),
            Stat(value: records, label: "PRs"),
        ]
    }

    private func block(_ index: Int, _ home: HomeModel? = nil) throws -> BlockPlan {
        let home = home ?? self.home()
        home.openOverview()
        guard case .overview(let overview) = home.path.last else { throw NoOverview() }
        overview.content.open(block: index)
        guard case .block(let plan) = overview.content.sheet else { throw NoOverview() }
        return plan
    }
}

private struct NoOverview: Error {}
