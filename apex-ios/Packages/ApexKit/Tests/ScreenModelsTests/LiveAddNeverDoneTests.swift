import Core
import Foundation
import ScreenModels
import Store
import TestSupport
import Testing
import Training

/// Add exercise with one never done (the catalogue page, 2026-12-22, build plan step 3: "Add exercise and Swap
/// start a never-done exercise as it says"): its sets are counted as it is, to fill in. Against the real store in
/// memory (`LiveFixture`: Upper Strength · Heavy Pull).
struct LiveAddNeverDoneTests {
    private let fixture: LiveFixture

    init() throws {
        fixture = try LiveFixture()
    }

    private func added(_ fields: ExerciseFields) throws -> LiveWorkout.Entry {
        let id = try fixture.store.add(fields)
        let (_, live) = try fixture.started()
        live.openAdd()
        live.pickRow(id)
        live.addPicked(next: false)
        let entry = try #require(live.workout.exercises.last)
        #expect(entry.exercise.id == id)
        return entry
    }

    @Test func oneCountedByTimeArrivesOnTheClock() throws {
        let entry = try added(ExerciseFields(name: "Hollow Hold", countedBy: .time(clock: .hold), weight: .none))
        #expect(entry.planned.amount == .seconds(0) && entry.isClocked)
        #expect(entry.rows.count == WorkoutChange.Plan.setsWhenNeverDone)
    }

    @Test func oneCountedByDistanceArrivesInMeters() throws {
        let entry = try added(ExerciseFields(name: "Sled Drag", countedBy: .distance, weight: .whole))
        #expect(entry.planned.amount == .meters(0) && entry.planned.exercise.takesWeight)
    }

    /// One added to the body asks its weight as "+ lb" does: the exercise says so, whatever its equipment.
    @Test func oneWithWeightAddedToTheBodyArrivesSigned() throws {
        let entry = try added(ExerciseFields(name: "Ring Dip", equipment: .bodyweight, weight: .added))
        #expect(entry.planned.amount == .reps(0) && entry.planned.exercise.weight == .added)
    }
}
