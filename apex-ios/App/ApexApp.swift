import Core
import Foundation
import OSLog
import ScreenModels
import Screens
import Store
import SwiftUI
import TestSupport
import Training
import UIKit
import Whoop

@main
struct ApexApp: App {
    #if DEBUG
        private static let isDebugBuild = true
    #else
        private static let isDebugBuild = false
    #endif

    private static let logger = Logger(subsystem: "com.cadre.apex", category: "App")

    /// The version and build Settings shows, "0.1.0 (1)": `MARKETING_VERSION` and `CURRENT_PROJECT_VERSION`
    /// (project.yml), which the build writes into the bundle's Info.plist.
    /// The Worker's key, which the build put in the built Info.plist from the Mac's Keychain
    /// (`scripts/whoop-worker-key.sh`); empty when it had none, and WHOOP is then unavailable. Never logged.
    private static var whoopKey: String {
        Bundle.main.object(forInfoDictionaryKey: "WhoopWorkerKey") as? String ?? ""
    }

    private static var version: String {
        let info = Bundle.main.infoDictionary ?? [:]
        let version = info["CFBundleShortVersionString"] as? String ?? ""
        let build = info["CFBundleVersion"] as? String ?? ""
        return "\(version) (\(build))"
    }

    /// The app, or why its database could not be opened.
    private let launch: Loaded<AppModel>
    /// What the state `-State` names does once its screen is shown (the system's dialog it opens), or nothing.
    private let afterShown: @MainActor () -> Void
    @Environment(\.scenePhase) private var scenePhase

    init() {
        let options = LaunchOptions(arguments: CommandLine.arguments, isDebugBuild: Self.isDebugBuild)
        if options.isUITest {
            UIView.setAnimationsEnabled(false)
        }
        var afterShown: @MainActor () -> Void = {}
        do {
            let app = try Self.model(for: options)
            launch = .loaded(app)
            // The lock-screen card's Log set reaches the app through this, also when the system launches the app in
            // the background for a tap.
            ApexIntents.answer(with: app)
            if let state = options.stateName.flatMap(DesignedState.init(rawValue:)) {
                afterShown = { _ = state.openSystemDialog(in: app) }
            }
        } catch {
            // Shown, not only logged, and the app does not stop: the phone has no console, and a launch that
            // ends at once says nothing.
            let failure = StorageFailure(reason: "The database could not be opened: \(error)")
            Self.logger.fault("\(failure.reason, privacy: .public)")
            launch = .failed(failure)
            ApexIntents.answer(with: nil)
        }
        self.afterShown = afterShown
    }

    var body: some Scene {
        WindowGroup {
            Group {
                switch launch {
                case .loaded(let model): RootScreen(model: model).task { afterShown() }
                case .failed(let failure): StorageFailedScreen(failure: failure)
                }
            }
            .preferredColorScheme(.dark)
            .onChange(of: scenePhase) { _, phase in
                if phase == .background { backUpInTheBackground() }
            }
        }
    }

    /// Leaving the app after a change makes a copy (issue 224, `BackupSchedule`). The system is asked for the
    /// time to finish it; if that runs out first, the copy is cancelled before it is moved in, so no half-written
    /// copy ever appears in the folder, and its changes wait for the next.
    private func backUpInTheBackground() {
        guard case .loaded(let app) = launch, app.backups != nil else { return }
        app.backUp(on: .wentToBackground)
        let copying = app.backingUp
        let time = BackgroundTime(named: "Backup") { copying?.cancel() }
        Task {
            await copying?.value
            time.end()
        }
    }

    /// The real app, or the state `-State` names: a designed state, or in a Debug build the real app with the device
    /// lab open at one exhibit. An unknown name stops the app and says which names exist: it never opens some other
    /// state under that name. A designed state never opens the database on disk. Throws when the real app's
    /// database cannot be opened.
    private static func model(for options: LaunchOptions) throws -> AppModel {
        guard let stateName = options.stateName else { return try realApp(options) }
        #if DEBUG
            if let exhibit = LabExhibit(stateName: stateName) {
                let app = try realApp(options)
                app.lab.open(at: exhibit)
                return app
            }
            let labStates = ". Lab states: \(LabExhibit.allCases.map(\.stateName).joined(separator: ", "))"
        #else
            let labStates = ""
        #endif
        guard let state = DesignedState(rawValue: stateName) else {
            stop(DesignedState.unknownMessage(for: stateName) + labStates)
        }
        return state.appModel()
    }

    /// The app on its own database: `apex.sqlite` in Application Support, which the phone's backup includes.
    /// Throws when the database cannot be opened: it is the source of truth, and there is nothing to run on.
    ///
    /// Under a UI test the database is `uitest.sqlite` beside it: the same code on a real file, and never Ben's
    /// data. That file is the only one ever removed, when the test asks to start from nothing.
    private static func realApp(_ options: LaunchOptions) throws -> AppModel {
        let database = URL.applicationSupportDirectory.appending(
            path: options.isUITest ? "uitest.sqlite" : "apex.sqlite")
        if options.isUITest, options.startsFresh {
            try Store.remove(at: database)
        }
        // The app's one clock: the real one, or under `-Today` (UI tests only) moved to that day, so a journey's day
        // is the same whatever day it runs on. Storage, the programs and the day all read it.
        let clock = LaunchClock(today: options.today)
        let now: @Sendable () -> Date = { clock.now() }
        // Storage rings the bell after every write, and the app reads again (decision 3B).
        let bell = StorageBell()
        let store = try Store(.file(database), now: now, bell: bell)
        // `-Weight` and `-Distance` (Debug only) store a units setting at launch, as Settings would.
        if let unit = options.weightUnit { try store.setWeightUnit(unit) }
        if let unit = options.distanceUnit { try store.setDistanceUnit(unit) }
        // `-Maxes` (a fresh UI test database only): 200 lb for every main lift, so Start begins at once.
        if options.storesMaxes {
            for lift in Program.mainLiftIDs(of: Program.builtIn) {
                try store.setEstimatedMax(200, for: lift)
            }
        }
        // Autoupdating: the day follows the phone into another time zone while the app is open.
        let today = { Day(now(), in: .autoupdatingCurrent) }
        // `-RunTwoDaysAgo` (a fresh UI test database only): the Home demo's run, 3.4 mi in 32 min, two days back
        // with no Pain after, so the check-in asks about it.
        if options.logsRunTwoDaysAgo {
            try store.saveRun(
                LoggedRun(
                    day: today().adding(days: -2),
                    meters: Measures.meters(3.4, in: .miles),
                    seconds: 32 * 60
                ))
        }
        // `-Running` (a fresh UI test database only): that program started today, the write Start makes.
        if let id = options.runningProgramID, Program.builtIn.contains(where: { $0.id == id }) {
            try store.startRun(of: id, on: today())
        }
        let programs = ProgramsModel(programs: Program.builtIn, storage: store, today: today, now: now)
        // Resources' link previews, through their one gateway (Ben's pick A, 2026-12-04): Apple's own, on the phone.
        // A UI test's app reaches no page: none is fetched, and every link keeps today's row.
        programs.linkPreviews = options.isUITest ? NoLinkPreviews() : SystemLinkPreviews()
        // Recovery is read through its gateway: WHOOP's readings once connected, in both builds (segment 16); until
        // then a Debug build reads the sample numbers and a Release build nothing. The one switch,
        // `RecoverySources.app(isDebugBuild:account:)`.
        let whoop = Self.whoop(options, store: store)
        // A workout in progress is shown on the lock screen; notifications, through their one gateway: a rest's end
        // while Settings' Rest timer is on (issue 153), a workout open two hours (issue 283), and the check-in's
        // morning, which Home schedules. A UI test's app shows none of them, and asks no permission.
        let notifications = options.isUITest ? nil : SystemNotifications()
        let app = AppModel(
            home: HomeModel(
                programs: programs, recovery: RecoverySources.app(isDebugBuild: Self.isDebugBuild, account: whoop)),
            bell: bell,
            presence: Self.presence(notifications, settings: store))
        app.home.version = Self.version
        app.home.recoveryAccount = whoop
        if let notifications {
            notifications.opened = { [weak app] kind in app?.open(kind) }
            app.home.notifications = notifications
        }
        backUp(app, store: store, database: database, bell: bell, options: options)
        #if DEBUG
            // A Debug build is APEX Dev, with a database of its own: the lab fills it with sample history, or
            // empties it. A Release build is APEX, and has neither.
            app.lab.sampleHistory = SampleHistoryModel(
                data: SampleHistory(
                    store: store, today: today, zone: { .autoupdatingCurrent }))
        #endif
        return app
    }

    /// The backup (issue 224, Ben's pick A): dated copies in the app's own iCloud Drive folder, made by themselves,
    /// with Settings › Backup on them (pick B), and Welcome back offered at launch when APEX is empty and a copy
    /// exists. A UI test's app never copies: its database is not Ben's, and it never reaches iCloud.
    private static func backUp(
        _ app: AppModel, store: Store, database: URL, bell: StorageBell, options: LaunchOptions
    ) {
        guard !options.isUITest else { return }
        let backups = Backups(
            database: store,
            destination: ICloudDrive.destination,
            files: .init(besideDatabase: database),
            bell: bell)
        app.backups = backups
        app.offerWelcomeBack()
    }

    /// WHOOP's account, its days saved in the database (`health_day`) so the card shows offline. A UI test's app
    /// reaches no network: it has none.
    private static func whoop(_ options: LaunchOptions, store: Store) -> WhoopAccount? {
        options.isUITest ? nil : WhoopAccount(configuration: WhoopConfiguration(workerKey: whoopKey), storage: store)
    }

    /// What shows the workout in progress: the lock screen's card and, through the notifications' gateway, a
    /// rest's end while Settings' Rest timer is on and a workout open two hours. None without the gateway.
    private static func presence(
        _ notifications: SystemNotifications?, settings: any NotificationSettingsStorage
    ) -> any WorkoutPresence {
        guard let notifications else { return NoPresence() }
        return PresenceGroup([
            LiveActivityPresence(),
            RestTimerSwitch(banner: NoticePresence.restOver(notifications), settings: settings),
            NoticePresence.longWorkout(notifications),
        ])
    }

    private static func stop(_ message: String) -> Never {
        logger.fault("\(message, privacy: .public)")
        fatalError(message)
    }
}

/// Time the system gives the app to finish something after it leaves the screen, ended when the work is done or
/// when the system says the time is up (`expired` is told first), whichever comes first.
@MainActor private final class BackgroundTime {
    private var task = UIBackgroundTaskIdentifier.invalid

    init(named name: String, expired: @escaping @MainActor () -> Void) {
        task = UIApplication.shared.beginBackgroundTask(withName: name) { [weak self] in
            expired()
            self?.end()
        }
    }

    func end() {
        guard task != .invalid else { return }
        UIApplication.shared.endBackgroundTask(task)
        task = .invalid
    }
}
