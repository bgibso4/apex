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
