import Core
import Foundation
import ScreenModels
import Store
import TestSupport
import Testing
import Training

/// The Program summary's Personal records and Protocols (design/export/app/summary.dc.html; summary-decisions, PRs,
/// "PRs: see all" and Protocols; plan 2026-12-02-program-summary, 15b), on the sample Pillars run from Monday
/// 2026-08-03, seen on Monday 2026-10-19 unless a test says otherwise.
struct ProgramSummaryRecordsTests: SummaryTesting {
    let fixture: LiveFixture

    init() throws {
        fixture = try LiveFixture()
        try fixture.store.startRun(of: "pillars", on: try #require(Day(iso: "2026-08-03")))
        fixture.today.iso = "2026-10-19"
    }

    /// Every lift whose est. 1RM rose in the run, its last est. 1RM and the rise: with no history before the run,
    /// from its first workout in it (NEEDS BEN 4). Sorted by the rise, every one shown.
    @Test func estimatedMaxesRiseFromTheLiftsFirstWorkoutWithNoEarlierHistory() throws {
        // Back Squat: 233 lb (200 × 5), then 245, then 257. Barbell Row: 117, then 128.
        try done(week: 1, session: "lower-strength-squat", sets: ["back-squat": [1: lift(200, 5)]])
        try done(week: 1, session: "upper-strength-heavy-pull", sets: ["barbell-row": [1: lift(100, 5)]])
        try done(week: 2, session: "lower-strength-squat", sets: ["back-squat": [1: lift(210, 5)]])
        try done(week: 2, session: "upper-strength-heavy-pull", sets: ["barbell-row": [1: lift(110, 5)]])
        try done(week: 3, session: "lower-strength-squat", sets: ["back-squat": [1: lift(220, 5)]])

        let records = try summary(on: home()).records

        #expect(
            records.estimatedMaxes.map(\.shown) == [
                ["Back Squat", "257 lb", "+24"],
                ["Barbell Row", "128 lb", "+11"],
            ])
        #expect(records.repRecords.isEmpty)
        #expect(records.count == 2)
    }

    /// With history before the run, of any run, the rise is over the est. 1RM it had when the run began.
    @Test func anEstimatedMaxRisesFromWhereTheRunFoundIt() throws {
        fixture.today.iso = "2026-08-20"
        try done(week: 1, session: "lower-strength-squat", sets: ["back-squat": [1: lift(240, 5)]])
        try fixture.store.startRun(of: "pillars", on: try #require(Day(iso: "2026-08-24")))
        try done(week: 1, session: "lower-strength-squat", sets: ["back-squat": [1: lift(230, 5)]])
        try done(week: 2, session: "lower-strength-squat", sets: ["back-squat": [1: lift(250, 5)]])
        fixture.today.iso = "2026-09-02"
        try fixture.store.endRun(on: fixture.today.day)

        let records = try summary(on: home()).records

        // 280 before the run (240 × 5), 292 at its end (250 × 5).
        #expect(records.estimatedMaxes.map(\.shown) == [["Back Squat", "292 lb", "+12"]])
    }

    /// Sets with no weight are no est. 1RM to rise from: a lift done unweighted before the run rises from its first
    /// weighted workout in it, and its row is never left out while the PRs count it (the review of #226).
    @Test func unweightedSetsAreNoBaseline() throws {
        fixture.today.iso = "2026-08-20"
        let bodyweight = ["weighted-pull-up": [1: SetValues(reps: 5)]]
        try done(week: 1, session: "upper-strength-heavy-pull", sets: bodyweight)
        try fixture.store.startRun(of: "pillars", on: try #require(Day(iso: "2026-08-24")))
        try done(week: 1, session: "upper-strength-heavy-pull", sets: bodyweight)
        try done(week: 2, session: "upper-strength-heavy-pull", sets: ["weighted-pull-up": [1: lift(35, 5)]])
        try done(week: 3, session: "upper-strength-heavy-pull", sets: ["weighted-pull-up": [1: lift(45, 5)]])
        fixture.today.iso = "2026-09-10"
        try fixture.store.endRun(on: fixture.today.day)

        let summary = try summary(on: home())

        // 41 lb (35 × 5), then 53 (45 × 5).
        #expect(summary.records.estimatedMaxes.map(\.shown) == [["Weighted Pull-up", "+53 lb", "+12"]])
        #expect(summary.top.stats[1] == SummaryStat([.number("1")], label: "PR"))
    }

    /// Rep records: the latest for each lift and rep count, newest first; three shown, the rest behind "Show N
    /// more", then "Show fewer" once open (turn 5).
    @Test func repRecordsAreTheLatestPerLiftAndCountNewestFirstThreeShown() throws {
        let sets1 = ["back-squat": [1: lift(200, 5)], "romanian-deadlift": [1: lift(100, 8)]]
        try done(week: 1, session: "lower-strength-squat", sets: sets1)
        let sets2 = ["barbell-row": [1: lift(100, 5)], "overhead-press": [1: lift(60, 8)]]
        try done(week: 1, session: "upper-strength-heavy-pull", sets: sets2)
        // A heavier 3: each a rep record, not an est. 1RM (205 × 3 is 226 lb against 233).
        let sets3 = ["back-squat": [1: lift(205, 3)], "romanian-deadlift": [1: lift(102.5, 5)]]
        try done(week: 2, session: "lower-strength-squat", sets: sets3)
        let sets4 = ["barbell-row": [1: lift(102.5, 3)], "overhead-press": [1: lift(62.5, 5)]]
        try done(week: 2, session: "upper-strength-heavy-pull", sets: sets4)
        try done(week: 3, session: "lower-strength-squat", sets: ["back-squat": [1: lift(207.5, 3)]])

        let records = try summary(on: home()).records

        #expect(records.estimatedMaxes.isEmpty)
        #expect(
            records.repRecords.map { "\($0.name) \($0.reps)\($0.weight)" } == [
                "Back Squat 3 reps · 207.5",
                "Barbell Row 3 reps · 102.5",
                "Overhead Press 5 reps · 62.5",
                "Romanian Deadlift 5 reps · 102.5",
            ])
        // Each on the day it was set: the fixture's clock does every workout on Thursday Aug 20.
        #expect(records.repRecords.first?.day == "Aug 20")
        #expect(records.shownRepRecords(expanded: false).count == 3)
        #expect(records.toggle(expanded: false) == "Show 1 more")
        #expect(records.shownRepRecords(expanded: true) == records.repRecords)
        #expect(records.toggle(expanded: true) == "Show fewer")
        #expect(records.count == 4)
    }

    /// A load added to the body is signed in every record and in Main lifts' start → end, as the summary demo
    /// writes "+35 → +55" and "5 reps · +55"; the change stays a change, "+22.5" (Ben, 2026-12-05, issue 375).
    @Test func aLoadAddedToTheBodyIsSigned() throws {
        let pull = "upper-strength-heavy-pull"
        try done(week: 1, session: pull, sets: ["weighted-pull-up": [1: lift(35, 5)]])
        try done(week: 2, session: pull, sets: ["weighted-pull-up": [1: lift(55, 5)]])
        // 57.5 × 3 is 63 lb, under 55 × 5's 64: a 3-rep record, not an est. 1RM.
        try done(week: 3, session: pull, sets: ["weighted-pull-up": [1: lift(57.5, 3)]])

        let summary = try summary(on: home())

        let change = try #require(summary.mainLifts.first { $0.exercise.id == "weighted-pull-up" })
        #expect([change.start, change.end] == ["+35", "+57.5"])
        #expect(change.change == .gain("+22.5"))
        #expect(summary.records.estimatedMaxes.map(\.shown) == [["Weighted Pull-up", "+64 lb", "+23"]])
        #expect(summary.records.repRecords.map { "\($0.reps)\($0.weight)" } == ["3 reps · +57.5"])
    }

    /// Three rep records or fewer: no toggle.
    @Test func threeRepRecordsNeedNoToggle() throws {
        try done(week: 1, session: "lower-strength-squat", sets: ["back-squat": [1: lift(200, 5)]])
        try done(week: 2, session: "lower-strength-squat", sets: ["back-squat": [1: lift(205, 1)]])

        let records = try summary(on: home()).records

        #expect(records.repRecords.map(\.reps) == ["1 rep · "])
        #expect(records.toggle(expanded: false) == nil)
    }

    /// The top card's PRs count the section's rows (summary-decisions, after turn 10: "corrected to 9 to match the
    /// section"), as Home's celebration card does: a lift that beat its est. 1RM twice is one PR.
    @Test func thePRsStatCountsTheSectionsRows() throws {
        try done(week: 1, session: "lower-strength-squat", sets: ["back-squat": [1: lift(200, 5)]])
        try done(week: 2, session: "lower-strength-squat", sets: ["back-squat": [1: lift(210, 5)]])
        try done(week: 3, session: "lower-strength-squat", sets: ["back-squat": [1: lift(220, 5)]])

        let summary = try summary(on: home())

        #expect(summary.records.count == 1)
        #expect(summary.top.stats[1] == SummaryStat([.number("1")], label: "PR"))
    }

    /// The model holds whether the rep records are open, for the designed state.
    @Test func theRecordsOpenAndClose() throws {
        let home = home()
        home.openSummary()
        guard case .summary(let model) = home.path.last else {
            Issue.record("No summary: \(home.path)")
            return
        }

        #expect(!model.recordsExpanded)
        model.recordsExpanded.toggle()
        #expect(model.recordsExpanded)
    }

    // MARK: - Protocols

    /// One row per protocol the program's sessions hold, warm-up then post-workout, in the order the week meets
    /// them: done in the workouts that ticked it of the workouts whose session holds it; moss at 75% or more.
    @Test func protocolsAreTickedOfTheWorkoutsThatHeldThem() throws {
        let jumpRope = ProtocolTick(.warmUp, "Jump Rope")
        let hips = ProtocolTick(.postWorkout, "Hip Mobility")
        try done(week: 1, session: "lower-strength-squat", ticked: [jumpRope, hips])
        try done(week: 1, session: "upper-strength-heavy-push")
        try done(week: 1, session: "upper-strength-heavy-pull", ticked: [jumpRope])
        try done(week: 1, session: "run-hips", ticked: [jumpRope])
        try done(week: 2, session: "lower-strength-squat")

        let groups = try summary(on: home()).protocols

        #expect(groups.map(\.title) == ["Pre-workout", "Post-workout"])
        #expect(
            groups[0].rows == [
                ProtocolGroup.Row(name: "Jump Rope", done: 3, held: 4),
                ProtocolGroup.Row(name: "Ankle Protocol", done: 0, held: 4),
                ProtocolGroup.Row(name: "Dynamic Warm-up", done: 0, held: 4),
            ])
        #expect(groups[1].rows.first == ProtocolGroup.Row(name: "Hip Mobility", done: 1, held: 4))
        #expect(groups[0].rows[0].isMet)
        #expect(!groups[1].rows[0].isMet)
        #expect(groups[0].rows[0].share == 0.75)
    }

    /// No workout held a protocol: nothing to say of it, so no section.
    @Test func withNoProtocolHeldThereAreNoProtocols() throws {
        try done(week: 1, session: "upper-strength-heavy-push")

        #expect(try summary(on: home()).protocols.isEmpty)
    }
}

extension RunRecords.EstimatedMax {
    /// What its row shows: the name, the est. 1RM and the rise.
    fileprivate var shown: [String] { [name, value, rise] }
}
