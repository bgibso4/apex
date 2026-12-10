import Core
import Store
import Synchronization
import Training

/// The real store, whose saves fail until told otherwise: what the real store cannot be made to do from here.
final class FailingHealthDays: HealthDayStorage {
    struct Refused: Error {}

    private let store: Store
    private let failing = Mutex(true)

    init(_ store: Store) {
        self.store = store
    }

    func stopFailing() { failing.withLock { $0 = false } }

    func saveHealthDays(_ days: [HealthDay], from source: HealthSource) throws {
        if failing.withLock({ $0 }) { throw Refused() }
        try store.saveHealthDays(days, from: source)
    }

    func healthDays(from source: HealthSource, between first: Day, and last: Day) throws -> [HealthDay] {
        try store.healthDays(from: source, between: first, and: last)
    }
}
