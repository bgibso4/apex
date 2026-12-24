import Foundation
import ScreenModels
import Store
import Testing
import Training

/// Session detail's fixture, shared by its read and edit tests: the Workout demo's Pillars, Upper Strength · Heavy
/// Pull of week 3 done on Thursday 2026-08-20, with the week before's to beat.
extension LiveFixture {
    /// Barbell Row last week at 160 × 8 and Weighted Pull-up at 42.5 × 8; today's 165 × 8 beats the row's est.
    /// 1RM and 45 × 5 the pull-up's 5-rep record. A short last set of the row (7 of 8), both rated, one
    /// warm-up protocol ticked. 1 h 23 m.
    func finishedSession() throws -> UUID {
        let row = SetValues(pounds: 160, reps: 8)
        try lastWeek([
            "barbell-row": [1: row, 2: row, 3: row, 4: row], "weighted-pull-up": [1: SetValues(pounds: 42.5, reps: 8)],
        ])
        let start = clock.now
        try store.startWorkout(week: 3, sessionID: "upper-strength-heavy-pull", at: start, in: .gmt)
        try store.tick(ProtocolTick(.warmUp, "Jump Rope"), at: start, in: .gmt)
        for number in 1...4 {
            try log("weighted-pull-up", number, SetValues(pounds: 45, reps: 5), at: start)
            try log("barbell-row", number, SetValues(pounds: 165, reps: number == 4 ? 7 : 8), at: start)
        }
        try log("copenhagen-plank", 1, SetValues(seconds: 30), at: start)
        try store.rate(exerciseID: "weighted-pull-up", rpe: 9)
        try store.rate(exerciseID: "barbell-row", rpe: 8)
        let id = try #require(try store.openWorkout()?.id)
        try store.finishWorkout(at: start.addingTimeInterval(83 * 60))
        return id
    }

    /// The demo's sample notes (`app/session.dc.html`).
    static let workoutNote = "Left shoulder a bit tight on pull-ups. Gym was busy, rested longer between rows."
    static let pullUpNote = "Grip gave out on the last set. Chalk next time."

    /// Writes notes on a finished workout the way Edit session does, through its one write.
    func writeNotes(_ id: UUID, _ texts: [Exercise.ID?: String]) throws {
        let workout = try #require(try store.finishedWorkout(id))
        var edit = try #require(SessionEdit(workout.record))
        edit.notes = WorkoutNotes(texts)
        try store.saveWorkout(id, edit)
    }

    private func log(_ id: String, _ number: Int, _ values: SetValues, at moment: Date) throws {
        try store.logSet(exerciseID: id, number: number, values: values, at: moment, in: .gmt)
    }

    func sessionDetail(_ id: UUID, recovery: (any RecoverySource)? = nil) -> SessionDetailModel {
        SessionDetailModel(id: id, storage: store, recovery: recovery, catalog: .samples)
    }

    static func page(of model: SessionDetailModel) throws -> SessionDetailPage {
        guard case .loaded(let page) = model.page else { throw NotLoaded() }
        return try #require(page)
    }

    private struct NotLoaded: Error {}
}

extension ExerciseCatalog {
    /// The Workout demo's programs with nothing edited: what `LiveFixture`'s Session detail reads.
    static let samples = ExerciseCatalog(programs: Program.samples, stored: StoredExercises())
}
