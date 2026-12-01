import ScreenModels
import Testing

/// The rules every plug into `WorkoutPresence` follows (`PlugQueue`): in order, once, a refusal asked again.
@MainActor struct PlugQueueTests {
    /// What reached the system, in order; refuses while `refusing`.
    private actor System {
        var made: [PlugQueue<Int>.Asked] = []
        var refusing = false

        func apply(_ asked: PlugQueue<Int>.Asked) -> Bool {
            guard !refusing else { return false }
            made.append(asked)
            return true
        }

        func refuse(_ value: Bool) { refusing = value }
    }

    /// Holds a change until the test lets it go.
    private actor Held {
        private var waiting: CheckedContinuation<Void, Never>?
        private var isReleased = false

        func wait() async {
            guard !isReleased else { return }
            await withCheckedContinuation { waiting = $0 }
        }

        func release() {
            isReleased = true
            waiting?.resume()
            waiting = nil
        }
    }

    @Test func changesReachTheSystemInOrderAndTheSameAgainChangesNothing() async {
        let system = System()
        let queue = PlugQueue<Int> { await system.apply($0) }

        queue.ask(.show(1))
        queue.ask(.show(1))
        queue.ask(.show(2))
        queue.ask(.end)
        queue.ask(.end)
        queue.ask(.show(2))
        await queue.settled()

        #expect(await system.made == [.show(1), .show(2), .end, .show(2)])
    }

    /// A change waits for the one before it: Discard then Start never reach the system the other way round, however
    /// long the first takes.
    @Test func aChangeWaitsForTheOneBefore() async {
        let system = System()
        let held = Held()
        let queue = PlugQueue<Int> { asked in
            if asked == .show(1) { await held.wait() }
            return await system.apply(asked)
        }

        queue.ask(.show(1))
        queue.ask(.end)
        // Long enough for an end that did not wait to arrive first.
        for _ in 0..<50 { await Task.yield() }
        #expect(await system.made.isEmpty)
        await held.release()
        await queue.settled()

        #expect(await system.made == [.show(1), .end])
    }

    /// The first change after launch goes, an end included: a card or banner left by an earlier launch is cleared.
    @Test func theFirstChangeAlwaysGoes() async {
        let system = System()
        let queue = PlugQueue<Int> { await system.apply($0) }

        queue.ask(.end)
        await queue.settled()

        #expect(await system.made == [.end])
    }

    @Test func aRefusedChangeIsAskedAgainAtTheNextRead() async {
        let system = System()
        let queue = PlugQueue<Int> { await system.apply($0) }
        await system.refuse(true)

        queue.ask(.show(1))
        await queue.settled()
        await system.refuse(false)
        queue.ask(.show(1))
        await queue.settled()

        #expect(await system.made == [.show(1)])
    }
}
