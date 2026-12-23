import Training

/// A row of the Program summary's Body part balance (design/export/app/summary.dc.html; summary-decisions 3b, locked,
/// and turns 4 and 5): a group, "Legs", 278 working sets, and the muscles under it, "Quads" 132, each with a grey bar.
/// A working set is a logged set; it counts where its exercise's muscles are primary movers (`Exercise.muscles`),
/// but for mobility and conditioning, which count nowhere (`Exercise.countsTowardBalance`).
public nonisolated struct BodyPartRow: Equatable, Sendable, Identifiable {
    public let name: String
    public let sets: Int
    /// Its bar's length: its sets' share of the largest group's, as the demo draws a muscle's and a group's alike.
    public let share: Double
    /// The muscles under a group, most sets first. None under a muscle, nor under a group whose only muscle with
    /// sets is its namesake (Chest; Core without Obliques), as the demo draws them.
    public let muscles: [Self]

    public var id: String { name }

    /// The groups the logged sets of `workouts` trained, most sets first, a tie in `BodyPart`'s order (a muscle's
    /// in `Muscle`'s). A group counts a set once, whichever of its muscles moved it; a muscle counts every set it
    /// moved (NEEDS BEN 21). A group or a muscle with no set is left out.
    static func rows(of workouts: [HistoryEntry]) -> [Self] {
        var groups: [BodyPart: Int] = [:]
        var muscles: [Muscle: Int] = [:]
        for entry in workouts {
            let trained = Dictionary(entry.trained.map { ($0.id, $0) }) { first, _ in first }
            for set in entry.record.sets where set.isLogged {
                guard let exercise = trained[set.exerciseID], exercise.countsTowardBalance else { continue }
                for part in exercise.bodyParts { groups[part, default: 0] += 1 }
                for muscle in exercise.muscles { muscles[muscle, default: 0] += 1 }
            }
        }
        let largest = Double(groups.values.max() ?? 1)
        func row(_ name: String, _ sets: Int, _ under: [Self] = []) -> Self {
            Self(name: name, sets: sets, share: Double(sets) / largest, muscles: under)
        }
        return mostFirst(BodyPart.allCases, counted: groups).map { part in
            let trained = mostFirst(part.muscles, counted: muscles)
            let under = trained.map(\.name) == [part.name] ? [] : trained
            return row(part.name, groups[part] ?? 0, under.map { row($0.name, muscles[$0] ?? 0) })
        }
    }

    /// `items` with a count, most first, keeping their order between equals.
    private static func mostFirst<Item: Hashable>(_ items: [Item], counted counts: [Item: Int]) -> [Item] {
        items.enumerated()
            .filter { (counts[$0.element] ?? 0) > 0 }
            .sorted { lhs, rhs in
                let left = counts[lhs.element] ?? 0
                let right = counts[rhs.element] ?? 0
                return left != right ? left > right : lhs.offset < rhs.offset
            }
            .map(\.element)
    }
}
