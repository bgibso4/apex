import Foundation
import Store
import Training

// The live workout's designed states read what was done the week before.
extension DesignedState {
    /// The same session the week before, done: what the demo's cards say under their targets ("Last 160 lb × 8 ·
    /// 8 · 8 · 8 · RPE 8", "Last 8 · 8 · 7 · RPE 7", "Last 0:30 · 0:30 · 0:25"), and what today's PRs beat.
    static func lastWeek(in store: Store, before start: Date) throws {
        let then = start.addingTimeInterval(-7 * 86_400)
        try store.startWorkout(week: 2, sessionID: "upper-strength-heavy-pull", at: then, in: .gmt)
        let sets: [(String, [SetValues])] = [
            ("barbell-row", Array(repeating: SetValues(pounds: 160, reps: 8), count: 4)),
            // So today's 45 × 5 is the demo's PR, "5-rep record · 45 lb": heavier for five reps than any set
            // before, under 42.5 × 8's est. 1RM (plan 2026-12-01-workout-finishing, rule 6).
            ("weighted-pull-up", Array(repeating: SetValues(pounds: 42.5, reps: 8), count: 4)),
            ("plyo-push-up", [SetValues(reps: 8), SetValues(reps: 8), SetValues(reps: 7)]),
            ("copenhagen-plank", [SetValues(seconds: 30), SetValues(seconds: 30), SetValues(seconds: 25)]),
            // The live demo's timed card: "Last 70 lb × 0:45 · 0:45 · 0:38". A session without the carry never
            // reads it.
            (
                "suitcase-carry",
                [
                    SetValues(pounds: 70, seconds: 45), SetValues(pounds: 70, seconds: 45),
                    SetValues(pounds: 70, seconds: 38),
                ]
            ),
            // The live demo's Plank to failure: "Last 0:52 · 0:47 · 0:41".
            ("plank", [SetValues(seconds: 52), SetValues(seconds: 47), SetValues(seconds: 41)]),
        ]
        for (id, values) in sets {
            for (index, set) in values.enumerated() {
                try store.logSet(
                    exerciseID: id, number: index + 1, values: set, at: then.addingTimeInterval(60), in: .gmt)
            }
        }
        try store.rate(exerciseID: "barbell-row", rpe: 8)
        try store.rate(exerciseID: "plyo-push-up", rpe: 7)
        try store.finishWorkout(at: then.addingTimeInterval(3600))
    }
}
