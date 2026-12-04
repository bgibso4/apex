/// Ben, 2026-12-03 (decisions page, card 19, "No, leave both out"): mobility and conditioning count toward no body
/// part in the Program summary's Body part balance. Nothing an exercise carries says which it is (a program's
/// `.work` slot holds power, core and movement work too), so the built-ins that are are named here. Their muscles
/// stay, for History's Body part filter and Exercise detail. An exercise Ben adds always counts (NEEDS BEN: a kind
/// he sets, a stored field with a row in New and Edit exercise, is his to design).
extension Exercise {
    /// Hip Mobility Flow and 90/90 Hip IR Lift-off (mobility), SkiErg Intervals and Sprints (conditioning).
    private static let outsideBalance: Set<ID> = [
        hipMobilityFlow.id, hipIRLiftOff.id, skiErgIntervals.id, sprints.id,
    ]

    /// Its sets count toward Body part balance.
    package var countsTowardBalance: Bool { !Self.outsideBalance.contains(id) }
}
