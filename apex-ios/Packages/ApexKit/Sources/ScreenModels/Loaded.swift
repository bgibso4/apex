import OSLog
import Training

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

nonisolated extension Loaded {
    /// What `read` gives, or its failure, logged as `what` could not be read: the phone has no console, so the
    /// reason is public text.
    static func reading(_ what: String, logger: Logger, _ read: () throws -> Value) -> Self {
        do {
            return .loaded(try read())
        } catch {
            let failure = StorageFailure(reason: String(describing: error))
            logger.error("\(what, privacy: .public) could not be read: \(failure.reason, privacy: .public)")
            return .failed(failure)
        }
    }
}

extension ProgramsStorage {
    /// The est. 1RMs in pounds by exercise, or the failure of their read, logged. A program's screens and the
    /// Workout tab plan a main lift's weight from one.
    func readEstimatedMaxes(logger: Logger) -> Loaded<[Exercise.ID: Double]> {
        .reading("The est. 1RMs", logger: logger) { try estimatedMaxes() }
    }
}

nonisolated extension Loaded: Equatable where Value: Equatable {}
nonisolated extension Loaded: Hashable where Value: Hashable {}
extension Loaded: Sendable where Value: Sendable {}
