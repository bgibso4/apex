import AppIntents
import ScreenModels
import Screens

/// The App Intents the app holds, all in Screens (the lock-screen card's Log set): Apple's build reads intents from
/// a package only through this list. The one file of the app that names AppIntents (scripts/gateways.txt).
nonisolated struct ApexIntents: AppIntentsPackage {
    static var includedPackages: [any AppIntentsPackage.Type] { [LockScreenIntents.self] }

    /// Hands the card's taps to `app`. Called in the app's `init`, which also runs when the system launches the app
    /// in the background for a tap: Apple's rule for an intent's dependency (an unregistered one traps). Nil when the
    /// database could not be opened: a tap then logs nothing.
    @MainActor static func answer(with app: AppModel?) {
        AppDependencyManager.shared.add(dependency: LogSetTarget(app: app))
    }
}
