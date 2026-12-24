import Foundation
import ScreenModels
import Store
import Training

extension DesignedState {
    /// Swap's states on Barbell Row's card (the live demo's Swap sheet): the sheet as it opens, Machine busy picked in
    /// its Add reason pill, Dumbbell Row swapped in for that reason, the card reading "for Barbell Row · Machine
    /// busy", and No equipment picked, Suggested reordered for it.
    var isSwap: Bool { [.liveSwap, .liveSwapReason, .liveSwapped, .liveSwapSuggested].contains(self) }

    /// The demo's first suggestion, which `liveSwapped` swaps in: not a built-in, so made as Ben would make it.
    static let swapsDumbbellRow = "Dumbbell Row"

    /// The Exercises part with Barbell Row's card open, its Swap tapped; the state's reason picked, then Dumbbell Row
    /// tapped, as the state shows.
    @MainActor func showSwap(on live: LiveWorkoutModel) {
        guard isSwap else { return }
        live.show(.exercises)
        live.open("barbell-row")
        live.swapTapped("barbell-row")
        guard self != .liveSwap, var picker = live.picker else { return }
        picker.pickReason(self == .liveSwapSuggested ? .noEquipment : .machineBusy)
        live.changePicker(picker)
        guard self == .liveSwapped,
            let row = picker.list.flatMap(\.rows).first(where: { $0.name == Self.swapsDumbbellRow })
        else { return }
        live.pickRow(row.id)
    }

    /// What the state's picker lists as done before the workout: Add exercise's other lifts, Swap's suggestions.
    func pickersLifts(in store: Store, before start: Date) throws {
        if isAddExercise { try Self.otherLifts(in: store, before: start) }
        if isSwap { try Self.swapSuggestions(in: store, before: start) }
    }

    /// One of the demo's suggestions done before: its last workout, every set at one weight.
    private struct DoneLift {
        let name: String
        let equipment: Equipment
        /// The library's own, where it has one of the name: then nothing is added.
        var builtIn: Exercise.ID?
        let daysAgo: Double
        let pounds: Double
        let reps: [Int]
        var rpe: Int?
    }

    /// The demo's four suggestions (its `SUGG`), made as Ben would make them: Dumbbell Row two weeks ago ("Last 60 lb
    /// × 10 · 10 · 10 · 9 · RPE 8"), Chest-Supported Row and T-Bar Row a month and more back, Inverted Row never
    /// done. Each trains the row's muscles, so Suggested lists them beside the built-in rows. T-Bar Row and Inverted
    /// Row are the library's; the other two are made as he would make them.
    static func swapSuggestions(in store: Store, before start: Date) throws {
        let row: Set<Muscle> = [.lats, .upperBack, .biceps]
        let done = [
            DoneLift(
                name: swapsDumbbellRow, equipment: .dumbbell, daysAgo: 14, pounds: 60, reps: [10, 10, 10, 9], rpe: 8),
            DoneLift(name: "Chest-Supported Row", equipment: .machine, daysAgo: 33, pounds: 90, reps: [10, 10, 9, 9]),
            DoneLift(
                name: "T-Bar Row",
                equipment: .landmine,
                builtIn: "t-bar-row",
                daysAgo: 47,
                pounds: 115,
                reps: [8, 8, 8, 8]
            ),
        ]
        for lift in done {
            let id =
                try lift.builtIn ?? store.add(ExerciseFields(name: lift.name, muscles: row, equipment: lift.equipment))
            let then = start.addingTimeInterval(-lift.daysAgo * 86_400)
            try store.startWorkoutWithoutProgram(at: then, in: .gmt)
            for (number, reps) in lift.reps.enumerated() {
                let values = SetValues(pounds: lift.pounds, reps: reps)
                try store.logSet(exerciseID: id, number: number + 1, values: values, at: then + 60, in: .gmt)
            }
            if let rpe = lift.rpe { try store.rate(exerciseID: id, rpe: rpe) }
            try store.finishWorkout(at: then + 3600)
        }
    }
}
