import Core
import Foundation
import ScreenModels
import Store
import TestSupport
import Testing
import Training

/// ••• › Reorder (the live demo's Reorder, `openReorder`, `reDone`; workout-decisions turn 416, Locked): the sheet
/// opens on the slots, finished under Done and the rest under Remaining; a drop moves a row; ✓ keeps the order, the
/// finished keeping their places, and lands on the Exercises part; ✕ keeps nothing. Against the real store in memory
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

    @Test func theSheetListsEverySlotASupersetAsOneRow() throws {
        let (_, live) = try fixture.started()

        live.openReorder()

        let sheet = try #require(live.reorderSheet)
        #expect(sheet.done.isEmpty)
        #expect(sheet.remaining.map(\.id) == Self.session)
        #expect(
            sheet.remaining.map(\.name) == [
                "Weighted Pull-up", "Barbell Row", "Overhead Press", "Superset", "Hammer Curl",
            ])
        #expect(sheet.remaining[3].members == "Plyo Push-up · Copenhagen Plank")
        #expect(sheet.remaining.allSatisfy { $0.tally == nil })
    }

    @Test func aFinishedSlotIsDoneWithItsTally() throws {
        let (_, live) = try fixture.started()
        try finishPullUps(live)

        live.openReorder()

        let sheet = try #require(live.reorderSheet)
        let sets = try #require(live.workout.exercises.first).rows.count
        #expect(sheet.done.map(\.id) == ["weighted-pull-up"])
        #expect(sheet.done.first?.tally == "\(sets)/\(sets) ✓")
        #expect(sheet.remaining.map(\.id) == Array(Self.session.dropFirst()))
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
        #expect(live.reorderSheet == nil)
        #expect(live.part == .exercises)
        #expect(live.cards.map(\.card.id) == order)
        #expect(try fixture.reopened().cards.map(\.card.id) == order)
    }

    @Test func cancellingKeepsNothing() throws {
        let (_, live) = try fixture.started()
        live.openReorder()
        live.dropRow("hammer-curl", at: 0)

        live.cancelReorder()

        #expect(live.reorderSheet == nil)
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

    @Test func aFailedKeepIsSaidAndTheSheetStays() throws {
        let failing = FailingStorage(fixture.store)
        let (_, live) = try fixture.started(failing)
        live.openReorder()
        live.dropRow("hammer-curl", at: 0)
        failing.failsWrites = true

        live.keepReorder()

        #expect(live.failureTitle == "Could not keep the order")
        #expect(live.reorderSheet?.remaining.first?.id == "hammer-curl")
    }
}
