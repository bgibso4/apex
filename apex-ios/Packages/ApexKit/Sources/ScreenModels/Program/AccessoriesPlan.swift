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

    /// `entries` are the app's finished workouts: only the run's own count, by their ids, as the block's So far
    /// takes them, and of those only a session that trains the exercise as an accessory (the same exercise as other
    /// work weighs something else). With no run, or outside its weeks, the first block with accessory work stands in
    /// for the one the run is in. Weights in `measures`.
    init(of program: Program, progress: RunProgress?, entries: [HistoryEntry], measures: Measures) {
        let week =
            progress?.week ?? program.blocks.firstIndex { $0.accessories != nil }.map {
                program.weeks(ofBlock: $0).lowerBound
            } ?? 1
        let blockIndex = program.blockIndex(ofWeek: week)
        let block = blockIndex.map { program.blocks[$0] }
        label = progress?.week == nil ? block?.name ?? "" : "This block"
        let parts = [block?.accessories, block?.rpeCap.map { "RPE ≤ \($0)" }].compactMap(\.self)
        note = parts.isEmpty ? nil : parts.joined(separator: " · ")
        let ids = Set(progress?.workouts.compactMap(\.id) ?? [])
        let workouts = entries.filter { $0.record.id.map(ids.contains) == true }
            .sorted { $0.record.startedAt < $1.record.startedAt }
        rows = program.accessories(inWeek: week).map { planned in
            let id = planned.exercise.id
            // Each workout's heaviest set, with its kilograms as typed (issue 262, 4).
            let lifted = workouts.filter { $0.session.plansAccessory(id) }.compactMap { entry in
                entry.record.sets.filter { $0.exerciseID == id && $0.isLogged && $0.values.pounds != nil }
                    .map(\.values).max { $0.pounds ?? 0 < $1.pounds ?? 0 }
            }
            let work = progress?.week == nil ? planned.work(by: "×") : "This week \(planned.work(by: "×"))"
            let weight =
                lifted.last.map {
                    [measures.loadWithUnit($0.pounds ?? 0, typed: $0.kilograms, as: planned.exercise.load)]
                }
                ?? []
            return Row(
                id: id,
                name: planned.exercise.name,
                line: ([work] + weight).joined(separator: " · "),
                change: Self.change(from: lifted.first?.pounds, to: lifted.last?.pounds, in: measures)
            )
        }
    }

    /// "+2.5 lb", "−5 lb", "No change". Nil with nothing lifted.
    private static func change(from first: Double?, to last: Double?, in measures: Measures) -> String? {
        guard let first, let last else { return nil }
        if last == first { return "No change" }
        return last > first
            ? "\(measures.gain(last - first)) \(measures.weightUnit)"
            : "−\(measures.weightWithUnit(first - last))"
    }
}
