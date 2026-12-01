/// What a plug into `WorkoutPresence` asks of the system, in order and once: a change the same as the last asked
/// changes nothing, every change waits for the one before it (two reads close together, or Discard then Start,
/// never reach the system the other way round), and one the system refused is forgotten so the next read asks
/// again. The first change after launch always goes, so what an earlier launch left behind is set right. The
/// lock-screen card and the rest-over banner each keep one, with their framework's call as `apply` (issue 153).
public final class PlugQueue<Value: Equatable & Sendable> {
    public enum Asked: Equatable, Sendable {
        case show(Value)
        case end
    }

    private let apply: @concurrent @Sendable (Asked) async -> Bool
    private var last: Asked?
    private var chain: Task<Void, Never>?

    /// `apply` makes a change and says whether it was made, off the main actor.
    public init(apply: @escaping @concurrent @Sendable (Asked) async -> Bool) {
        self.apply = apply
    }

    public func ask(_ asked: Asked) {
        guard asked != last else { return }
        last = asked
        let previous = chain
        let apply = apply
        chain = Task { [weak self] in
            await previous?.value
            let made = await apply(asked)
            if !made, self?.last == asked { self?.last = nil }
        }
    }

    // periphery:ignore - awaited by the Mac tests, which check what reached the system and in what order
    /// Waits for every change asked so far.
    public func settled() async {
        await chain?.value
    }
}
