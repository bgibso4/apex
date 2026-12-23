import Core
import Foundation
import ScreenModels
import Store
import TestSupport
import Testing
import Training

/// ••• › Reorder (the live demo's Reorder, `openReorder`, `reDone`; workout-decisions turn 416, Locked; in place on
/// the Exercises part, Ben 2026-12-22): it opens on the slots, finished under Done and the rest under Remaining; a
/// drop moves a row; ✓ keeps the order, the finished keeping their places; ✕ keeps nothing. Against the real store in memory
/// (`LiveFixture`: the Workout demo's Pillars, on Thursday 2026-08-20, Upper Strength · Heavy Pull).
struct LiveWorkoutReorderTests {
    private let fixture: LiveFixture

    init() throws {
        fixture = try LiveFixture()
    }

    private static let session = ["weighted-pull-up", "barbell-row", "overhead-press", "plyo-push-up", "hammer-curl"]

    /// Every set of the Weighted Pull-up logged, straight to the store.
    private func finishPullUps(_ live: LiveWorkoutModel) throws {
        let entry = try #require(live.workout.exercises.first)
        for row in entry.rows {
            try fixture.store.logSet(
                exerciseID: entry.exercise.id, number: row.number, values: row.values, at: fixture.clock.now, in: .gmt)
        }
    }

    @Test func itListsEverySlotASupersetAsOneRow() throws {
        let (_, live) = try fixture.started()

        live.openReorder()

        let draft = try #require(live.reorder)
        #expect(draft.done.isEmpty)
        #expect(draft.remaining.map(\.id) == Self.session)
        #expect(
            draft.remaining.map(\.name) == [
                "Weighted Pull-up", "Barbell Row", "Overhead Press", "Superset", "Hammer Curl",
            ])
        #expect(draft.remaining[3].members == "Plyo Push-up · Copenhagen Plank")
        #expect(draft.remaining.allSatisfy { $0.tally == nil })
    }

    @Test func aFinishedSlotIsDoneWithItsTally() throws {
        let (_, live) = try fixture.started()
        try finishPullUps(live)

        live.openReorder()

        let draft = try #require(live.reorder)
        let sets = try #require(live.workout.exercises.first).rows.count
        #expect(draft.done.map(\.id) == ["weighted-pull-up"])
        #expect(draft.done.first?.tally == "\(sets)/\(sets) ✓")
        #expect(draft.remaining.map(\.id) == Array(Self.session.dropFirst()))
    }

    /// ✓: the finished keep their places, the remaining fill the rest in the order dropped; the cards follow it,
    /// the Exercises part shows, and a kill keeps it.
    @Test func keepingTheOrderMovesTheCardsAndSurvivesAKill() throws {
        let (_, live) = try fixture.started()
        try finishPullUps(live)
        live.openReorder()

        live.dropRow("hammer-curl", at: 0)
        live.dropRow("plyo-push-up", at: 1)
        live.keepReorder()

        let order = [
            "weighted-pull-up", "hammer-curl", "plyo-push-up", "copenhagen-plank", "barbell-row", "overhead-press",
        ]
        #expect(live.reorder == nil)
        #expect(live.part == .exercises)
        #expect(live.cards.map(\.card.id) == order)
        #expect(try fixture.reopened().cards.map(\.card.id) == order)
    }

    /// Reorder is drawn on the Exercises part (Ben, 2026-12-22: "re-order on the screen instead of in that new
    /// sheet"), so it opens there from any part, and the end button waits until it is left.
    @Test func itOpensOnTheExercisesPartAndHoldsTheEndButton() throws {
        let (_, live) = try fixture.started()
        live.show(.warmUp)

        live.openReorder()

        #expect(live.isReordering)
        #expect(live.part == .exercises)
        #expect(!live.canEnd)
        live.cancelReorder()
        #expect(!live.isReordering)
        #expect(live.canEnd)
    }

    /// One edit of the workout at a time: Reorder does not open over Edit sets.
    @Test func itDoesNotOpenWhileEditingSets() throws {
        let (_, live) = try fixture.started()
        live.editSets()

        live.openReorder()

        #expect(!live.isReordering)
    }

    @Test func cancellingKeepsNothing() throws {
        let (_, live) = try fixture.started()
        live.openReorder()
        live.dropRow("hammer-curl", at: 0)

        live.cancelReorder()

        #expect(live.reorder == nil)
        #expect(try fixture.store.openWorkout()?.order == [])
        #expect(live.cards.first?.card.id == "weighted-pull-up")
    }

    /// Pick-up and drop play Ben's light tap (`WorkoutMoment.reorder`).
    @Test func pickUpAndDropPlayTheLightTap() throws {
        let (_, live) = try fixture.started()
        live.openReorder()

        live.liftRow()
        #expect(live.felt?.tap == .light)
        #expect(live.felt?.count == 1)
        live.dropRow("hammer-curl", at: 0)
        #expect(live.felt?.count == 2)
    }

    @Test func aFailedKeepIsSaidAndTheReorderStays() throws {
        let failing = FailingStorage(fixture.store)
        let (_, live) = try fixture.started(failing)
        live.openReorder()
        live.dropRow("hammer-curl", at: 0)
        failing.failsWrites = true

        live.keepReorder()

        #expect(live.failureTitle == "Could not keep the order")
        #expect(live.reorder?.remaining.first?.id == "hammer-curl")
    }
}
