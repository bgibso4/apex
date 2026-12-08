import Core
import Training

/// The recovery source the app is composed with: the one switch. A wearable's account once connected (WHOOP's,
/// segment 16), in both builds. Until then a Debug build, which is what the phone runs today, reads the sample, so
/// Home's Recovery card can be seen working, and a Release build has none, so Home leaves the card out. The sample's
/// numbers must never reach a build Ben trains with as if they were his recovery.
public enum RecoverySources {
    public static func app(
        isDebugBuild: Bool, account: (any RecoveryAccount & RecoverySource)? = nil
    ) -> (any RecoverySource)? {
        let fallback: (any RecoverySource)? = isDebugBuild ? SampleRecovery() : nil
        guard let account else { return fallback }
        return ConnectedOrFallback(account: account, fallback: fallback)
    }
}
