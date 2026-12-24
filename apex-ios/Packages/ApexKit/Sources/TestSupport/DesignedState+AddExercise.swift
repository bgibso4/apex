import Foundation
import ScreenModels
import Store
import Training

extension DesignedState {
    /// Add exercise's states: the sheet as it opens (Recent), a row picked, its Filter page, and a new exercise made
    /// from a search that found nothing.
    var isAddExercise: Bool {
        [.liveAdd, .liveAddPicked, .liveAddFilter, .liveAddNoMatch, .liveAddNewExercise, .liveAddMade].contains(self)
    }

    /// ••• › Add exercise on the Exercises part; Lat Pulldown picked, the Filter page pushed, or "Viking Press"
    /// searched for, its form opened and kept, as the state shows. The demo searches "Landmine Press", which the
    /// library of 171 holds, so a name it lacks stands in.
    @MainActor func showAddExercise(on live: LiveWorkoutModel) {
        guard isAddExercise else { return }
        live.show(.exercises)
        live.openAdd()
        if self == .liveAddPicked { live.pickRow("lat-pulldown") }
        if self == .liveAddFilter, var picker = live.picker {
            picker.openFilter()
            live.changePicker(picker)
        }
        guard [.liveAddNoMatch, .liveAddNewExercise, .liveAddMade].contains(self), var picker = live.picker else {
            return
        }
        picker.search = "Viking Press"
        live.changePicker(picker)
        guard self != .liveAddNoMatch else { return }
        live.newExerciseTapped()
        if self == .liveAddMade { live.newExercise?.save() }
    }

    /// The live demo's other lifts done this past month (its `DB`: "Barbell Bench Press · 2 days ago, 3 × 135 lb ×
    /// 5", Lat Pulldown 5 days ago, Back Squat over a month ago), each a workout without a program, so Add exercise's
    /// Recent has the demo's spread above what is never done and what today's workout holds.
    static func otherLifts(in store: Store, before start: Date) throws {
        let lifts: [(daysAgo: Int, sets: [(Exercise.ID, SetValues)])] = [
            (35, [("back-squat", SetValues(pounds: 185, reps: 5))]),
            (
                5,
                [
                    ("lat-pulldown", SetValues(pounds: 120, reps: 10)), ("face-pulls", SetValues(pounds: 40, reps: 15)),
                    ("db-curls", SetValues(pounds: 30, reps: 10)),
                ]
            ),
            (4, [("lateral-raises", SetValues(pounds: 15, reps: 15))]),
            (3, [("tricep-pushdown", SetValues(pounds: 50, reps: 12))]),
            (
                2,
                [
                    ("bench-press", SetValues(pounds: 135, reps: 5)),
                    ("incline-bench-press", SetValues(pounds: 95, reps: 8)),
                ]
            ),
        ]
        for (daysAgo, sets) in lifts {
            let then = start.addingTimeInterval(-Double(daysAgo) * 86_400)
            try store.startWorkoutWithoutProgram(at: then, in: .gmt)
            for (id, values) in sets {
                for number in 1...3 {
                    try store.logSet(
                        exerciseID: id, number: number, values: values, at: then.addingTimeInterval(60), in: .gmt)
                }
            }
            try store.finishWorkout(at: then.addingTimeInterval(3600))
        }
    }
}
