import Core
import ScreenModels
import Store
import Training

extension DesignedState {
    /// The Run demo as it opens (design/export/app/run.dc.html): the demo's twelve runs, seen on Thu, Aug 20, on the
    /// Run tab.
    @MainActor func runTab() -> AppModel {
        let programs = ProgramsModel.samples(today: .mockToday) { store in
            for run in LoggedRun.samples(endingOn: .mockToday) { try store.saveRun(run) }
        }
        let app = AppModel(selectedTab: .run, home: HomeModel(programs: programs))
        // The tab reads when first shown: shown here, so the picture has its page.
        app.run.appear()
        return app
    }
}
