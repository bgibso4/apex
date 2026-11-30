/// What comes of reading the app's data: what was read, or that the read failed. A screen's model holds one for
/// what it shows, and the app holds one for its launch. There is no third case, so a failure can never be shown as
/// no data.
public nonisolated enum Loaded<Value> {
    case loaded(Value)
    case failed(StorageFailure)
}

nonisolated extension Loaded {
    /// What was read, seen as something else. A failure stays the failure it is.
    public func map<New>(_ transform: (Value) -> New) -> Loaded<New> {
        switch self {
        case .loaded(let value): .loaded(transform(value))
        case .failed(let failure): .failed(failure)
        }
    }
}

nonisolated extension Loaded: Equatable where Value: Equatable {}
nonisolated extension Loaded: Hashable where Value: Hashable {}
extension Loaded: Sendable where Value: Sendable {}
