import Training

/// The recovery source the app is composed with: the one switch. A Debug build, which is what the phone runs
/// today, reads the sample, so Home's Recovery card can be seen working; a Release build has none, and Home leaves
/// the card out until Whoop's source exists (segment 16). The sample's numbers must never reach a build Ben trains
/// with as if they were his recovery.
public enum RecoverySources {
    public static func app(isDebugBuild: Bool) -> (any RecoverySource)? {
        isDebugBuild ? SampleRecovery() : nil
    }
}
