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
        // The tabs do not know each other: what one asks of another goes through here. Home's Start Workout and
        // Preview session land on the Workout tab, on today (home-decisions 4c). The Workout tab's cards do what
        // Home's do: Programs is pushed over Home, and Resume is Home's write.
        home.showWorkout = { [weak self] in
            self?.workout.showToday()
            self?.selectedTab = .workout
        }
        workout.choosePrograms = { [weak self] in
            self?.selectedTab = .home
            self?.home.openPrograms()
        }
        workout.resume = { [weak self] in self?.home.resume() }
        workout.readAgain = { [weak self] in self?.refresh() }
        workout.sessionDetail = { [home] in home.sessionDetail($0) }
        progress.sessionDetail = { [home] in home.sessionDetail($0) }
        bell?.listen { [weak self] in
            // Storage rings on the thread that wrote, and every write is made from a screen's model.
            MainActor.assumeIsolated { self?.refresh() }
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
