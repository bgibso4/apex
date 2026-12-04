/// Several plugs told the same, in order: the lock-screen card and the rest-over banner (issue 153).
public struct PresenceGroup: WorkoutPresence {
    private let plugs: [any WorkoutPresence]

    public init(_ plugs: [any WorkoutPresence]) {
        self.plugs = plugs
    }

    public func show(_ glance: WorkoutGlance) {
        for plug in plugs { plug.show(glance) }
    }

    public func end() {
        for plug in plugs { plug.end() }
    }

    public func settled() async {
        for plug in plugs { await plug.settled() }
    }
}
