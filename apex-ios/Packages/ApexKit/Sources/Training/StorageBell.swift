import Synchronization

/// What rings when the data changes (Ben, 2026-12-01, decision 3B: "We're just going to send a notification.
/// Anyone who cares is going to subscribe to the notification and will update itself"). Storage rings it after
/// every write that went through; whoever shows data listens and reads again. The writer does not know who
/// listens. It is ours, so the database library stays swappable behind its gateway.
public final class StorageBell: Sendable {
    private let listeners = Mutex<[@Sendable () -> Void]>([])

    public init() {}

    /// Calls `listener` at every ring from now on, on the thread that rang.
    public func listen(_ listener: @escaping @Sendable () -> Void) {
        listeners.withLock { $0.append(listener) }
    }

    /// Tells every listener that the data changed. A listener may write in turn: the list is copied first.
    public func ring() {
        for listener in listeners.withLock({ $0 }) {
            listener()
        }
    }
}
