import Foundation
import ScreenModels
import Store
import Training

/// A workout without a program, live (plan 2026-12-04-workout-without-a-program, PR B; the pictures Ben chose from,
/// docs/decisions/2026-12-04-workout-without-a-program/img/): no program running, the live demo's other lifts done
/// this past month as workouts without one (`otherLifts`), and a workout without a program open on the day the
/// mocks are drawn on.
extension DesignedState {
    var isWithoutProgram: Bool {
        [.liveWithoutProgramEmpty, .liveWithoutProgramPicker, .liveWithoutProgramExercises].contains(self)
    }

    /// Mock 2a, just started (0:08); mock 3, its Add exercise with Barbell Bench Press picked; mock 4a, 18:40 in,
    /// Bench done 3/3, Landmine Press (never done, one set) open, Lat Pulldown waiting.
    @MainActor func liveWithoutProgram() -> AppModel {
        let started = Date(timeIntervalSince1970: 1_787_234_400)  // 2026-08-20T14:00:00Z
        let elapsed: TimeInterval = self == .liveWithoutProgramExercises ? 18 * 60 + 40 : 8
        let programs = ProgramsModel.samples(today: .mockToday, now: started.addingTimeInterval(elapsed)) { store in
            try Self.otherLifts(in: store, before: started)
            try store.startWorkoutWithoutProgram(at: started, in: .gmt)
            guard self == .liveWithoutProgramExercises else { return }
            let landmine = try store.add(ExerciseFields(name: "Landmine Press"))
            try store.addToWorkout("bench-press", plan: .init(sets: 3, kind: .reps, amount: 5), order: nil)
            try store.addToWorkout(landmine, plan: .init(last: nil, neverDone: 1), order: nil)
            // Written in one millisecond, the adds would tie on their time and fall in a random order: the order is
            // given (`addToWorkout`'s Do it next writes it so).
            try store.addToWorkout(
                "lat-pulldown",
                plan: .init(sets: 3, kind: .reps, amount: 10),
                order: ["bench-press", landmine, "lat-pulldown"])
            for number in 1...3 {
                try store.logSet(
                    exerciseID: "bench-press",
                    number: number,
                    values: SetValues(pounds: 135, reps: 5),
                    at: started.addingTimeInterval(Double(number) * 120),
                    in: .gmt)
            }
            try store.skipRest()
        }
        let app = AppModel(home: HomeModel(programs: programs))
        guard let live = app.workout.live else { fatalError("The fixture workout did not open") }
        if self == .liveWithoutProgramPicker {
            live.openAdd()
            live.pickRow("bench-press")
        }
        return app
    }
}
