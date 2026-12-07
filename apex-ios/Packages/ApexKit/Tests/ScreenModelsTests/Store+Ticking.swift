import Foundation
import Store
import Synchronization

extension Store {
    /// An in-memory store whose clock moves on a minute at every reading, from `start`: for a test of the order
    /// things were logged in. The store keeps when a row was logged to the millisecond and orders rows of one
    /// millisecond by id (data.md, "A clock is not an order"), so two saves in a row on the real clock can share an
    /// instant and come back in either order (issue 392).
    static func ticking(from start: Date) throws -> Store {
        let tick = Mutex(start)
        return try Store(
            .inMemory,
            now: {
                tick.withLock {
                    $0 += 60; return $0
                }
            })
    }
}
