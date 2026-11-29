/// A read or an opening of the app's data that failed, and why. It is shown on the screen as it is: the phone has
/// no console, and a failure that looks like no data would never be found.
public nonisolated struct StorageFailure: Equatable, Sendable {
    public let reason: String

    public init(reason: String) {
        self.reason = reason
    }
}
