import Core
import Foundation
import ScreenModels
import Store
import Training

// What a designed state is built from. A fixture that cannot be made is a mistake in this file, so it stops with
// a message: no state is ever shown on something else instead.

extension Day {
    static func fixture(_ iso: String) -> Day {
        guard let day = Day(iso: iso) else { fatalError("The fixture day \(iso) is not a day") }
        return day
    }
}

extension ProgramsModel {
    /// Programs over the mock's sample programs, with `run` as the current run (paused since `pausedOn`, when
    /// that is given), or as the run that ended last when `endedOn` is its last day, and `maxes` as the est. 1RMs,
    /// in pounds by lift: all read back from a database of the state's own in memory, on `today`. `workout` writes
    /// what a state's workout holds; `now` is the moment its clock reads, in UTC. `programs` are the sample
    /// programs, or a demo switch's version of them.
    @MainActor static func samples(
        programs: [Program] = Program.samples,
        run: ProgramRun? = nil,
        pausedOn: Day? = nil,
        endedOn: Day? = nil,
        maxes: [Exercise.ID: Double] = [:],
        today: Day,
        now: Date = .now,
        workout: (Store) throws -> Void = { _ in }
    ) -> ProgramsModel {
        do {
            let store = try Store(.inMemory)
            if let run { try store.startRun(of: run.programID, on: run.startedOn) }
            if let pausedOn { try store.pauseRun(on: pausedOn) }
            if let endedOn { try store.endRun(on: endedOn) }
            for (lift, pounds) in maxes { try store.setEstimatedMax(pounds, for: lift) }
            try workout(store)
            return ProgramsModel(
                programs: programs, storage: store, today: { today }, now: { now }, zone: { .gmt })
        } catch {
            fatalError("The fixture store could not be made: \(error)")
        }
    }
}

extension ProgramRun {
    /// The demos' run: Pillars from Monday 2026-08-03.
    static let pillars = ProgramRun(programID: "pillars", startedOn: .fixture("2026-08-03"))
}

extension Day {
    /// The day the mocks are drawn on: Thursday 2026-08-20.
    static let mockToday = Day.fixture("2026-08-20")
    /// The day the Workout demo's rest day is drawn on: Wednesday 2026-08-19.
    static let mockRestDay = Day.fixture("2026-08-19")
}
