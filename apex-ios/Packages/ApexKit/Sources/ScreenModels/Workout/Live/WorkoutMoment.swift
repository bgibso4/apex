/// The moments of a live workout a haptic may mark (decisions spec, 2: the nine moments; this build has four of
/// them: the rest reaching zero, the RPE slider, timed sets and Reorder come with what draws them). None plays
/// yet: Ben picks each one in the device lab first (`LiveWorkoutModel.felt(_:)`).
nonisolated enum WorkoutMoment: Sendable {
    case finished
    case setLogged
    case setUnlogged
    case protocolTicked
}
