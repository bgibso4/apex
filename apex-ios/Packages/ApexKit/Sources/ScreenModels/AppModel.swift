import Observation

/// The app's state: the selected tab and one model per tab.
@Observable public final class AppModel {
    public var selectedTab: AppTab
    public let home: HomeModel
    #if DEBUG
        /// The device lab. Debug builds only.
        public let lab = LabModel()
    #endif

    public init(selectedTab: AppTab = .home, home: HomeModel) {
        self.selectedTab = selectedTab
        self.home = home
        home.showWorkout = { [weak self] in self?.selectedTab = .workout }
    }

    /// Reads again what the screens show. Called when the app comes back from the background: it may have been
    /// left open overnight.
    public func refresh() {
        home.refresh()
    }
}
