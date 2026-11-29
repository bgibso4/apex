/// What comes of reading the app's data: what was read, or that the read failed. A screen's model holds one for
/// what it shows, and the app holds one for its launch. There is no third case, so a failure can never be shown as
/// no data.
public nonisolated enum Loaded<Value> {
    case loaded(Value)
    case failed(StorageFailure)
}

extension Loaded: Equatable where Value: Equatable {}
