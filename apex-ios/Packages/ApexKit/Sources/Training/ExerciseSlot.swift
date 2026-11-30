/// One place in a session's order: an exercise on its own, or a superset, whose members are done in rounds. The
/// members are exercises as a program writes them (`SessionExercise`) or as one week asks them (`PlannedExercise`).
public enum ExerciseSlot<Member: Equatable & Sendable>: Equatable, Sendable {
    case single(Member)
    case superset([Member])

    /// The slot's exercises, a superset's in their order. Each member of a superset is an exercise of its own
    /// (design/export/workout-notes.md: "Each member of a superset counts as one exercise").
    public var members: [Member] {
        switch self {
        case .single(let member): [member]
        case .superset(let members): members
        }
    }

    /// The slot with each member seen as something else. A member that gives nothing is left out, and a slot left
    /// with none is no slot.
    public func compactMap<New>(_ transform: (Member) -> New?) -> ExerciseSlot<New>? {
        switch self {
        case .single(let member):
            return transform(member).map(ExerciseSlot<New>.single)
        case .superset(let members):
            let kept = members.compactMap(transform)
            return kept.isEmpty ? nil : .superset(kept)
        }
    }
}
