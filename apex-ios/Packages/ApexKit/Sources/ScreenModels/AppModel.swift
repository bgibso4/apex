import Foundation
import OSLog
import Observation
import Training

/// The app's state: the selected tab and one model per tab.
@Observable public final class AppModel {
    public var selectedTab: AppTab
    public let home: HomeModel
    /// The Workout tab, over the same read of the run as Home.
    public let workout: WorkoutModel
    /// The Progress tab, over the same read of the run as Home.
    public let progress: ProgressModel
    /// The Run tab, over the same storage.
    public let run: RunModel
    /// The Program review, shown over the whole app while it is open (3c): from the Done of the run's last session,
    /// or a summary's "Replay the story", until ✕ or View program summary.
    public private(set) var review: ProgramReviewModel?
    /// The backup (issue 224): copies made by themselves, in APEX and APEX Dev. Nil where nothing is copied: a
    /// designed state, a picture, a UI test. The app sets it.
    public var backups: (any BackupLibrary)? {
        didSet { home.backups = backups }
    }
    /// Welcome back, over the whole app before Home (Ben's pick B5, 2026-12-08): on a fresh install, while APEX holds
    /// no record and a copy exists. Nil once restored or started fresh, and until `offerWelcomeBack` found a copy.
    public private(set) var welcome: WelcomeBackModel?
    /// The launch's wait for its look for a copy, while an empty APEX waits on it (issue 428): the app shows the
    /// launch's own ground meanwhile, never Home, so Welcome back is the first thing seen. It ends when the look-up
    /// answers or after `copyWaitLimit`, whichever comes first. Nil when APEX holds a record, so Home shows at once
    /// and no launch waits on iCloud. A test waits on it.
    public private(set) var lookingForCopy: Task<Void, Never>?
    /// The look-up itself, which a stalled iCloud may never end: a test waits on it.
    private(set) var copyLookUp: Task<Void, Never>?
    /// How long an empty APEX's launch waits on iCloud for a copy before it shows Home (issue 428). A copy found
    /// later is not put over Home: Settings › Backup lists it.
    public static let copyWaitLimit: Duration = .seconds(3)
    /// The copy last asked for, while it is being made: a test waits on it.
    public private(set) var backingUp: Task<Void, Never>?
    #if DEBUG
        /// The device lab. Debug builds only.
        public let lab = LabModel()
    #endif

    /// `bell` is what storage rings after a write: the app reads again at every ring (decision 3B), so a write on
    /// one tab reaches the others without either knowing the other. `presence` shows the workout in progress on
    /// the lock screen (issue 153).
    public init(
        selectedTab: AppTab = .home,
        home: HomeModel,
        bell: StorageBell? = nil,
        presence: any WorkoutPresence = NoPresence()
    ) {
        self.home = home
        workout = WorkoutModel(programs: home.programs, presence: presence)
        progress = home.programs.progress()
        run = home.programs.runLog()
        // A workout in progress opens the app on it (decision 4, default A).
        self.selectedTab = workout.live == nil ? selectedTab : .workout
        // The tabs do not know each other: what one asks of another goes through here. Home's Preview session lands
        // on the Workout tab, on today (home-decisions 4c), and its Start Workout starts today's session there, the
        // tab's own Start (Ben, 2026-12-03). The Workout tab's cards do what Home's do: Programs is pushed over
        // Home, and Resume is Home's write.
        home.showWorkout = { [weak self] in
            self?.workout.showToday()
            self?.selectedTab = .workout
        }
        home.startWorkout = { [weak self] in
            self?.workout.showToday()
            self?.workout.start()
            self?.selectedTab = .workout
        }
        home.startWithoutProgram = { [weak self] in
            self?.workout.showToday()
            self?.workout.logWithoutProgram()
            self?.selectedTab = .workout
        }
        workout.choosePrograms = { [weak self] in
            self?.selectedTab = .home
            self?.home.openPrograms()
        }
        workout.resume = { [weak self] in self?.home.resume() }
        workout.readAgain = { [weak self] in self?.refresh() }
        workout.finished = { [weak self] in self?.openReview(after: $0) }
        workout.completed = { [weak self] in self?.backUp(on: .workoutFinished) }
        workout.sessionDetail = { [home] in home.sessionDetail($0) }
        progress.sessionDetail = { [home] in home.sessionDetail($0) }
        progress.makePastPrograms = { [home] in home.pastPrograms() }
        // History's run rows, on Home's path and the Workout tab's: the Run tab's detail sheet, over where he is.
        home.programs.showRun = { [run] in run.show($0, then: $1) }
        home.programs.replay = { [weak self] in self?.replay($0) }
        bell?.listen { [weak self] in
            // Storage rings on the thread that wrote, and every write is made on the main actor: from a screen's model,
            // or a recovery account's update (`RecoveryAccount.update()`, `@MainActor`).
            MainActor.assumeIsolated { self?.refresh() }
        }
    }

    /// Asks the backup for the copy `event` calls for (`BackupSchedule`): made off the main thread, its outcome in
    /// the backup's status.
    public func backUp(on event: BackupSchedule.Event) {
        guard let backups else { return }
        backingUp = Task { await backups.copy(on: event) }
    }

    /// At launch, before the first frame: Welcome back when APEX holds no record and a copy is in iCloud Drive. Only
    /// an empty APEX looks, and Home waits for the answer (`lookingForCopy`) for `limit` at most. A read that fails,
    /// or a copy found after the limit, offers nothing: Settings › Backup still lists the copies.
    public func offerWelcomeBack(waitingAtMost limit: Duration = copyWaitLimit) {
        guard let backups else { return }
        let storage = home.programs.storage
        do {
            guard try !storage.holdsRecords() else { return }
        } catch {
            logWelcomeBackFailure(error)
            return
        }
        let wait = Task {
            defer { lookingForCopy = nil }
            // try? because a cancelled sleep is the look-up answering first: the wait is over either way.
            try? await Task.sleep(for: limit)
        }
        lookingForCopy = wait
        copyLookUp = Task {
            defer { wait.cancel() }
            do {
                let newest = try await backups.copies().first
                // Home already shows once the wait is over: Welcome back never comes over it.
                guard lookingForCopy == wait, let newest,
                    // Again: storage may have been written while the copies were looked up.
                    try !storage.holdsRecords()
                else { return }
                welcomeBack(with: newest, from: backups)
            } catch {
                logWelcomeBackFailure(error)
            }
        }
    }

    private func logWelcomeBackFailure(_ error: any Error) {
        Logger(subsystem: "com.cadre.apex", category: "ScreenModels").error(
            "Welcome back could not look for a copy: \(String(describing: error), privacy: .public)")
    }

    /// Welcome back over the app, offering `copy`: what `offerWelcomeBack` found, or a designed state's.
    @discardableResult package func welcomeBack(with copy: BackupCopy, from backups: any BackupLibrary)
        -> WelcomeBackModel
    {
        let storage = home.programs.storage
        let welcome = WelcomeBackModel(
            copy: copy,
            backups: backups,
            holdsRecords: { try storage.holdsRecords() },
            now: home.programs.now(),
            zone: home.programs.zone()
        )
        welcome.close = { [weak self] in self?.welcome = nil }
        self.welcome = welcome
        return welcome
    }

    /// The Program review over the app when finished workout `id` did the run's last session. ✕ closes it on Home,
    /// Home's path emptied; View program summary closes it on Home with the run's summary pushed, so its Back lands
    /// on Home.
    package func openReview(after id: UUID) {
        guard let review = home.review(after: id) else { return }
        show(review)
    }

    /// The story of `summary`'s run over the app, as a replay: its ✕ closes it on that summary, where it was.
    private func replay(_ summary: ProgramSummaryModel) {
        show(home.programs.review(replaying: summary))
    }

    /// `review` over the app, until it is left: for Home, its path emptied, for the run's summary over Home, or back
    /// to what was under it.
    private func show(_ review: ProgramReviewModel) {
        review.leave = { [weak self, weak review] leaving in
            guard let self, let review else { return }
            self.review = nil
            switch leaving {
            case .back: return
            case .home: home.path = []
            case .summary: home.path = [.summary(review.summary)]
            }
            selectedTab = .home
        }
        self.review = review
    }

    /// A notification tapped: the check-in's opens Home with its sheet open (plan 2026-12-03-run-check-in, part 2),
    /// the two-hour alert and the rest's end the workout. A check-in no longer due opens Home alone.
    public func open(_ kind: Notice.Kind) {
        review = nil
        switch kind {
        case .painCheckIn:
            selectedTab = .home
            home.path = []
            home.refresh()
            home.checkIn.ask()
        case .longWorkout, .restOver:
            selectedTab = .workout
        }
    }

    /// Reads again what the screens show. Called when the app comes back from the background: it may have been
    /// left open overnight.
    public func refresh() {
        home.refresh()
        workout.refresh()
        // Progress and Run read when shown: at once while it is the tab he is on.
        progress.storageChanged()
        if selectedTab == .progress { progress.appear() }
        run.storageChanged()
        if selectedTab == .run { run.appear() }
    }
}
