import Foundation
import Testing
import Training

/// What counts as a PR (home-decisions, "App-wide · what counts as a PR"; plan 2026-12-01-workout-finishing, rules
/// 1 to 5): an est. 1RM above the best before, or the heaviest weight for 1, 3, 5, 8, 12 or 15 reps, a set counting
/// for every tracked count at or below its reps. One tag per exercise: the record-setting set with the best est. 1RM.
struct PersonalRecordTests {
    private static let moment = Date(timeIntervalSince1970: 1_800_000_000)

    private func set(_ number: Int, _ pounds: Double?, _ reps: Int?, logged: Bool = true) -> LoggedSet {
        LoggedSet(
            exerciseID: "barbell-row",
            number: number,
            values: SetValues(pounds: pounds, reps: reps),
            loggedAt: logged ? Self.moment : nil)
    }

    /// Epley's est. 1RMs are equal in fractions that a `Double` rounds apart (the review of #166): 175 × 2 and
    /// 160 × 5 are both 186⅔ lb, and today's computed a hair higher. Equal is never a record.
    @Test func anEqualEstimatedMaxIsNoRecordWhateverTheRounding() {
        #expect(PersonalRecord.of([set(1, 160, 5)], history: LiftHistory(heaviest: [2: 175])) == nil)
        #expect(PersonalRecord.of([set(1, 255, 29)], history: LiftHistory(heaviest: [21: 295])) == nil)
        #expect(
            PersonalRecord.of([set(1, 162.5, 5)], history: LiftHistory(heaviest: [2: 175]))?.kind
                == .estimatedMax(pounds: 162.5 * 35 / 30))
    }

    @Test func aFirstTimeSetsNoRecord() {
        #expect(PersonalRecord.of([set(1, 160, 8)], history: nil) == nil)
        #expect(PersonalRecord.of([set(1, 160, 8)], history: LiftHistory(heaviest: [:])) == nil)
    }

    @Test func aHeavierEstimatedMaxIsARecord() {
        let history = LiftHistory(heaviest: [8: 160])
        let record = PersonalRecord.of([set(1, 165, 8)], history: history)
        // The demo's Barbell Row: 165 × 8 is an est. 1RM of 209 lb, "Est. 1RM PR · 209 lb".
        #expect(record == PersonalRecord(set: 1, kind: .estimatedMax(pounds: 165 * 38 / 30), beaten: 160 * 38 / 30))
    }

    @Test func equalIsNotARecord() {
        #expect(PersonalRecord.of([set(1, 160, 8)], history: LiftHistory(heaviest: [8: 160])) == nil)
    }

    /// A rep record keeps the set's weight as typed in kilograms, to be shown as typed (issue 262, 4).
    @Test func aRepRecordKeepsTheKilogramsTyped() {
        let history = LiftHistory(heaviest: [1: 300, 5: 215])
        let typed = LoggedSet(
            exerciseID: "barbell-row",
            number: 1,
            values: SetValues(pounds: 225, reps: 6, kilograms: 102.05),
            loggedAt: Self.moment)
        #expect(PersonalRecord.of([typed], history: history)?.kind == .reps(5, pounds: 225, kilograms: 102.05))
    }

    @Test func aRepRecordWithoutAHigherEstimatedMax() {
        // 225 × 6 (e1RM 270) against 300 × 1 (e1RM 310) and 215 × 5: the 5-rep record, not the est. 1RM.
        let history = LiftHistory(heaviest: [1: 300, 5: 215])
        let record = PersonalRecord.of([set(1, 225, 6)], history: history)
        #expect(record == PersonalRecord(set: 1, kind: .reps(5, pounds: 225), beaten: 215))
    }

    @Test func aSetCountsForTrackedCountsAtOrBelowItsReps() {
        // 7 reps counts for 5, not for 8: no 8-rep record from it, though 8 reps were lifted lighter before.
        let history = LiftHistory(heaviest: [8: 100, 5: 200, 1: 400])
        #expect(PersonalRecord.of([set(1, 150, 7)], history: history) == nil)
        // A history set of 7 reps counts as a 5-rep record to beat.
        let fromSeven = LiftHistory(heaviest: [7: 210, 1: 400])
        #expect(PersonalRecord.of([set(1, 205, 5)], history: fromSeven) == nil)
        #expect(
            PersonalRecord.of([set(1, 215, 5)], history: fromSeven)
                == PersonalRecord(set: 1, kind: .reps(5, pounds: 215), beaten: 210))
    }

    @Test func aCountNeverDoneBeforeIsNoRecord() {
        // Nothing of 12 or more reps before: 100 × 12 sets no 12-rep record (rule 4), and its e1RM is lower.
        let history = LiftHistory(heaviest: [5: 200])
        #expect(PersonalRecord.of([set(1, 100, 12)], history: history) == nil)
    }

    @Test func theBestSetHoldsTheTagAndTheEarliestOnATie() {
        let history = LiftHistory(heaviest: [8: 160])
        let sets = [set(1, 165, 8), set(2, 170, 8), set(3, 170, 8)]
        #expect(PersonalRecord.of(sets, history: history)?.set == 2)
    }

    @Test func onlyLoggedSetsWithWeightAndRepsCount() {
        let history = LiftHistory(heaviest: [8: 160])
        #expect(PersonalRecord.of([set(1, 200, 8, logged: false)], history: history) == nil)
        #expect(PersonalRecord.of([set(1, nil, 8)], history: history) == nil)
        #expect(PersonalRecord.of([set(1, 200, nil)], history: history) == nil)
        #expect(PersonalRecord.of([set(1, 0, 8)], history: history) == nil)
    }

    /// Rule 6: a rep record is named by the largest tracked count it beat.
    @Test func aRepRecordIsNamedByTheLargestCountItBeat() {
        // 160 × 12 beats the 12-, 8- and 5-rep records (100 lb for 12) and not the 3-rep one (150 for 3) or the
        // est. 1RM (400 × 1).
        let history = LiftHistory(heaviest: [1: 400, 3: 150, 12: 100])
        #expect(PersonalRecord.of([set(1, 160, 12)], history: history)?.kind == .reps(12, pounds: 160))
    }

    /// Rule 6: a set that beats both is named for its est. 1RM.
    @Test func anEstimatedMaxRecordIsNamedSoWhenItAlsoBeatsReps() {
        let history = LiftHistory(heaviest: [5: 200])
        #expect(PersonalRecord.of([set(1, 210, 5)], history: history)?.kind == .estimatedMax(pounds: 210 * 35 / 30))
    }
}
