import Core
import ScreenModels
import Store
import Training

extension DesignedState {
    /// The Run demo as it opens (design/export/app/run.dc.html): the demo's twelve runs, seen on Thu, Aug 20, on the
    /// Run tab. Its sheets go on from there through the model's own calls: the first recent row's detail (Detail), and
    /// its ••• › Edit run (Edit); Log a run (Log), and on its calendar the 17th, three days back (Log, past). Show all
    /// (Runs) and the trend tiles (Trends) push their pages.
    @MainActor func runTab() -> AppModel {
        let programs = ProgramsModel.samples(today: .mockToday) { store in
            for run in LoggedRun.samples(endingOn: .mockToday) { try store.saveRun(run) }
        }
        let app = AppModel(selectedTab: .run, home: HomeModel(programs: programs))
        // The tab reads when first shown: shown here, so the picture has its page.
        app.run.appear()
        let newest = LoggedRun.samples(endingOn: .mockToday)[0].id
        switch self {
        case .runDetail: app.run.open(newest)
        case .runEdit:
            app.run.open(newest)
            app.run.edit()
        case .runLog: app.run.openLog()
        case .runLogPast:
            app.run.openLog()
            app.run.logging?.day = Day.mockToday.adding(days: -3)
        case .runRuns: app.run.showAll()
        case .runTrends: app.run.openTrends()
        default: break
        }
        return app
    }
}
