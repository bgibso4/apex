/// What a screen that reads from storage holds: what it read, or that the read failed. There is no third case, so
/// a failed read can never be shown as no data.
public nonisolated enum Loaded<Value> {
    case loaded(Value)
    case failed(StorageFailure)
}

extension Loaded: Equatable where Value: Equatable {}
extension Loaded: Sendable where Value: Sendable {}
