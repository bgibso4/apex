/// What Edit sets' ✓ keeps for one exercise of the workout in progress (plan 2026-12-03-edit-sets): its new count,
/// the sets it removed (each not logged, by the number it had), and the sets it added after the last (not logged,
/// with the numbers each copied). Written in one transaction with every other exercise's
/// (`WorkoutStorage.editSets`); drawn before then by `WorkoutRecord.applying(_:)`.
public struct SetsEdit: Equatable, Sendable {
    public let exerciseID: Exercise.ID
    /// How many sets it has from now on: what the plan's count gives way to.
    public private(set) var count: Int
    /// The numbers the removed sets had before the edit. Every set after one moves down, with all it holds.
    public private(set) var removed: Set<Int>
    /// The added sets' numbers, in order: the sets numbered after every set kept.
    public private(set) var added: [SetValues]

    public init(exerciseID: Exercise.ID, count: Int, removed: Set<Int> = [], added: [SetValues] = []) {
        self.exerciseID = exerciseID
        self.count = count
        self.removed = removed
        self.added = added
    }

    /// Whether ✓ has anything of this exercise's to keep. An added set removed again is no change.
    public var isChange: Bool { !removed.isEmpty || !added.isEmpty }

    /// The count before the edit.
    package var before: Int { count + removed.count - added.count }

    /// The number set `number` (as the edit shows it) had before the edit; nil for an added one.
    package func numberBefore(_ number: Int) -> Int? {
        guard before >= 1 else { return nil }
        let kept = (1...before).filter { !removed.contains($0) }
        return kept.indices.contains(number - 1) ? kept[number - 1] : nil
    }

    /// Takes set `number`, as the edit shows it, away: one that was there before is removed, an added one is
    /// unmade. A number past the last does nothing.
    public mutating func remove(_ number: Int) {
        guard (1...count).contains(number) else { return }
        if let was = numberBefore(number) {
            removed.insert(was)
        } else {
            added.remove(at: number - (count - added.count) - 1)
        }
        count -= 1
    }

    /// A set after the last, not logged, with `values`.
    public mutating func add(_ values: SetValues) {
        added.append(values)
        count += 1
    }
}
