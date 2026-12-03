/// The sheet open over a program's screen, its preview or its overview: a main lift's weeks, or a block's plan.
public nonisolated enum ProgramSheet: Equatable, Identifiable, Sendable {
    case lift(LiftPlan)
    case block(BlockPlan)
    case accessories(AccessoriesPlan)

    public var id: String {
        switch self {
        case .lift(let plan): "lift.\(plan.id)"
        case .block(let plan): "block.\(plan.id)"
        case .accessories: "accessories"
        }
    }
}
