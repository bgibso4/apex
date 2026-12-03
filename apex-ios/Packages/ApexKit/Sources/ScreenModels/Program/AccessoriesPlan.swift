import Foundation
import Training

/// Progression's Accessories sheet (overview-decisions, turn 7: 10b Locked, "One Accessories row opening a sheet of
/// them"). Design: the overview demo's sheet (design/export/Program Overview Demo.dc.html): "They step up when they
/// feel easy", This block with its work and RPE cap, a row an accessory with "This week 3×10 · 185 lb" and its change
/// since the run began, "+10 lb" or "No change". A program not started (its preview) has the plainest of it: its
/// first block with accessory work, by name, and each accessory's first week of work (overview-decisions, "Stand-ins
/// / to come": "the Accessories sheet for a program not started").
public nonisolated struct AccessoriesPlan: Equatable, Sendable {
    public struct Row: Equatable, Identifiable, Sendable {
        public let id: Exercise.ID
        public let name: String
        /// "This week 4×8 · 145 lb" with a run, the weight the one he last lifted; "4×8" in a preview.
        public let line: String
        /// "+2.5 lb", "No change": the weight last lifted against the run's first. Nil with none lifted.
        public let change: String?
    }

    public let title = "Accessories"
    public let line = "They step up when they feel easy"
    /// "This block" with a run; with none, the block's name.
    public let label: String
    /// "3×10–12 · RPE ≤ 8": the block's accessory work and its cap. Nil for a block that states neither.
    public let note: String?
    public let rows: [Row]

    /// `entries` are the app's finished workouts: only the run's own count. With no run, or outside its weeks, the
    /// first block with accessory work stands in for the one the run is in.
    init(of program: Program, progress: RunProgress?, entries: [HistoryEntry]) {
        let week =
            progress?.week ?? program.blocks.firstIndex { $0.accessories != nil }.map {
                program.weeks(ofBlock: $0).lowerBound
            } ?? 1
        let blockIndex = program.blockIndex(ofWeek: week)
        let block = blockIndex.map { program.blocks[$0] }
        label = progress?.week == nil ? block?.name ?? "" : "This block"
        let parts = [block?.accessories, block?.rpeCap.map { "RPE ≤ \($0)" }].compactMap(\.self)
        note = parts.isEmpty ? nil : parts.joined(separator: " · ")
        let runs = progress.map { progress in entries.filter { $0.run.isSameRun(as: progress.run) } } ?? []
        let workouts = runs.map(\.record).sorted { $0.startedAt < $1.startedAt }
        rows = program.accessories(inWeek: week).map { planned in
            let lifted = workouts.compactMap { workout in
                workout.sets.filter { $0.exerciseID == planned.exercise.id && $0.isLogged }.compactMap(\.values.pounds)
                    .max()
            }
            let work = progress?.week == nil ? planned.work(by: "×") : "This week \(planned.work(by: "×"))"
            return Row(
                id: planned.exercise.id,
                name: planned.exercise.name,
                line: ([work] + (lifted.last.map { [Measures.standard.weightWithUnit($0)] } ?? [])).joined(
                    separator: " · "),
                change: Self.change(from: lifted.first, to: lifted.last)
            )
        }
    }

    /// "+2.5 lb", "-5 lb", "No change". Nil with nothing lifted.
    private static func change(from first: Double?, to last: Double?) -> String? {
        guard let first, let last else { return nil }
        if last == first { return "No change" }
        let measures = Measures.standard
        return last > first
            ? "\(measures.gain(last - first)) \(measures.weightUnit)"
            : "−\(measures.weightWithUnit(first - last))"
    }
}
