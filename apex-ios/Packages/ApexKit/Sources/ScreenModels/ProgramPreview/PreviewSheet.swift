/// The sheet open over a program's preview: a main lift's weeks, or a block's plan.
public nonisolated enum PreviewSheet: Equatable, Identifiable, Sendable {
    case lift(LiftPlan)
    case block(BlockPlan)

    public var id: String {
        switch self {
        case .lift(let plan): "lift.\(plan.id)"
        case .block(let plan): "block.\(plan.id)"
        }
    }
}
