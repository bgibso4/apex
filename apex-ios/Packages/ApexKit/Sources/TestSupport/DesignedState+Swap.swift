import Foundation
import ScreenModels
import Store
import Training

extension DesignedState {
    /// Swap's states on Barbell Row's card (the live demo's Swap sheet): the sheet as it opens, Machine busy picked in
    /// its Add reason pill, and Dumbbell Row swapped in for that reason, the card reading "for Barbell Row · Machine
    /// busy".
    var isSwap: Bool { [.liveSwap, .liveSwapReason, .liveSwapped].contains(self) }

    /// The demo's first suggestion, which `liveSwapped` swaps in: not a built-in, so made as Ben would make it.
    static let swapsDumbbellRow = "Dumbbell Row"

    /// The Exercises part with Barbell Row's card open, its Swap tapped; Machine busy picked, then Dumbbell Row
    /// tapped, as the state shows.
    @MainActor func showSwap(on live: LiveWorkoutModel) {
        guard isSwap else { return }
        live.show(.exercises)
        live.open("barbell-row")
        live.swapTapped("barbell-row")
        guard self != .liveSwap, var picker = live.picker else { return }
        picker.pickReason(.machineBusy)
        live.changePicker(picker)
        guard self == .liveSwapped,
            let row = picker.sections.flatMap(\.rows).first(where: { $0.name == Self.swapsDumbbellRow })
        else { return }
        live.pickRow(row.id)
    }

    /// What the state's picker lists as done before the workout: Add exercise's other lifts, Swap's Dumbbell Row.
    func pickersLifts(in store: Store, before start: Date) throws {
        if isAddExercise { try Self.otherLifts(in: store, before: start) }
        if isSwap { try Self.dumbbellRow(in: store, before: start) }
    }

    /// The demo's Dumbbell Row, two weeks ago in a workout without a program: "Last 60 lb × 10 · 10 · 10 · 9 · RPE 8"
    /// (its `SUGG`).
    static func dumbbellRow(in store: Store, before start: Date) throws {
        let id = try store.add(
            ExerciseFields(name: swapsDumbbellRow, muscles: [.lats, .upperBack], equipment: .dumbbell))
        let then = start.addingTimeInterval(-14 * 86_400)
        try store.startWorkoutWithoutProgram(at: then, in: .gmt)
        for (number, reps) in [10, 10, 10, 9].enumerated() {
            let values = SetValues(pounds: 60, reps: reps)
            try store.logSet(exerciseID: id, number: number + 1, values: values, at: then + 60, in: .gmt)
        }
        try store.rate(exerciseID: id, rpe: 8)
        try store.finishWorkout(at: then + 3600)
    }
}
