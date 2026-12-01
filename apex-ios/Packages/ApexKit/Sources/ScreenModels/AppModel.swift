import Observation

/// The app's state: the selected tab and one model per tab.
@Observable public final class AppModel {
    public var selectedTab: AppTab
    public let home: HomeModel
    /// The Workout tab, over the same read of the run as Home.
    public let workout: WorkoutModel
    #if DEBUG
        /// The device lab. Debug builds only.
        public let lab = LabModel()
    #endif

    public init(selectedTab: AppTab = .home, home: HomeModel) {
        self.selectedTab = selectedTab
        self.home = home
        workout = WorkoutModel(programs: home.programs)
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
    }

    /// Reads again what the screens show. Called when the app comes back from the background: it may have been
    /// left open overnight.
    public func refresh() {
        home.refresh()
        workout.refresh()
    }
}
