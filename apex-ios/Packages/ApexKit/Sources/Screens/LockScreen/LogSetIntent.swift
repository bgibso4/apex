import AppIntents
import ScreenModels

/// The lock-screen card's Log set (issue 153, layout "5+"): the one App Intent, and the only file of the package that
/// names AppIntents (scripts/gateways.txt). The system runs it in the app's
/// process, launching the app in the background when it is not running, after Face ID. All it does is hand the tap
/// to the live workout, whose rule (`LiveWorkoutModel.logFromCard`) decides whether anything is logged.
struct LogSetIntent: LiveActivityIntent {
    static let title: LocalizedStringResource = "Log Set"
    /// Face ID first, as the page says: the lock screen is anyone's.
    static let authenticationPolicy: IntentAuthenticationPolicy = .requiresAuthentication
    /// The card's button only: not an action in Shortcuts or Spotlight.
    static let isDiscoverable = false

    @Parameter(title: "Exercise") var exerciseID: String
    @Parameter(title: "Set") var set: Int
    /// The words the card showed, so a card drawn before the sets changed logs nothing.
    @Parameter(title: "Button") var button: String

    @Dependency private var app: LogSetTarget

    init() {}

    init(_ exercise: WorkoutGlance.Current, button: String) {
        exerciseID = exercise.exerciseID
        set = exercise.set
        self.button = button
    }

    // The system may run it twice for one tap: the second finds the set logged and the words changed, and logs
    // nothing.
    func perform() async throws -> some IntentResult {
        await app.logFromCard(exerciseID, set: set, button: button)
        return .result()
    }
}

/// What the card's taps reach: the app's model, or none when the app could not open its database. The app registers
/// it with Apple's `AppDependencyManager` once per launch, in its `init`, before any tap is answered
/// (`App/ApexIntents.swift`).
public nonisolated struct LogSetTarget: Sendable {
    let app: AppModel?

    public init(app: AppModel?) {
        self.app = app
    }

    @MainActor func logFromCard(_ exerciseID: String, set number: Int, button: String) {
        app?.workout.live?.logFromCard(exerciseID, set: number, button: button)
    }
}

/// The intents this package holds, for the app's and the extension's lists (`App/ApexIntents.swift`,
/// `Widgets/ApexWidgets.swift`): Apple's build reads intents from a package only through them.
public nonisolated struct LockScreenIntents: AppIntentsPackage {}
