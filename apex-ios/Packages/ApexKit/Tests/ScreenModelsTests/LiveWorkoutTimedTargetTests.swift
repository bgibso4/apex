import Foundation
import ScreenModels
import Testing
import Training

/// A timed card's target (the live demo's open cards): a clocked set time heads it, ahead of the cap, as "3 × 0:45
/// · RPE ≤ 8" and "3 × 0:30 · RPE ≤ 7"; the demo writes sets of reps with the cap alone ("RPE ≤ 8").
struct LiveWorkoutTimedTargetTests {
    private func card(_ id: String, in live: LiveWorkoutModel) throws -> ExerciseCard {
        try #require(live.cards.first { $0.card.id == id }?.card)
    }

    /// The Workout demo's Pillars with the live demo's carry: the sample's plank is work with no cap.
    @Test func aSetTimeIsInTheTargetAndRepsAreNot() throws {
        let (_, live) = try LiveFixture.withCarry().started()

        #expect(try card("suitcase-carry", in: live).target == "3 × 0:45 · RPE ≤ 8")
        #expect(try card("copenhagen-plank", in: live).target == "3 × 0:30")
        #expect(try card("barbell-row", in: live).target == "RPE ≤ 8")
    }

    /// One set's time stands alone; a time not clocked (the Easy Run) gets none. Ben's Tuesday: the Hip Mobility
    /// Flow, one set of 6:30, and the Easy Run.
    @Test func oneSetTimeStandsAloneAndAnUnclockedTimeHasNone() throws {
        let (_, live) = try LiveFixture.bensTuesday().started()

        #expect(try card("hip-mobility-flow", in: live).target == "6:30")
        #expect(try card("easy-run", in: live).target == nil)
    }
}
