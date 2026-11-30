import Core
import Foundation
import ScreenModels
import Store
import TestSupport
import Testing
import Training

struct AppModelTests {
    /// The app left in the background shows what it read before. Coming back, it reads again.
    @Test func comingBackRefreshesWhatHomeShows() throws {
        let store = try Store(.inMemory)
        let today = try #require(Day(iso: "2026-08-20"))
        let programs = ProgramsModel(programs: Program.samples, storage: store) { today }
        let app = AppModel(home: HomeModel(programs: programs))
        #expect(app.home.program == .loaded(.none(eyebrow: nil)))

        try store.startRun(of: "summit", on: today)
        app.refresh()

        guard case .loaded(.active(let home)) = app.home.program else {
            Issue.record("Home still shows what it read before: \(app.home.program)")
            return
        }
        #expect(home.card.name == "Summit")
    }

    /// Home's Start Workout and Preview session open the Workout tab, as the Home demo wires them.
    @Test(arguments: [true, false])
    func aWorkoutDaysButtonsSelectTheWorkoutTab(primary: Bool) throws {
        let store = try Store(.inMemory)
        try store.startRun(of: "pillars", on: try #require(Day(iso: "2026-08-03")))
        let today = try #require(Day(iso: "2026-08-20"))
        let programs = ProgramsModel(programs: Program.samples, storage: store) { today }
        let app = AppModel(home: HomeModel(programs: programs))
        guard case .loaded(.active(let home)) = app.home.program, case .workout = home.today else {
            Issue.record("Home does not show a workout day: \(app.home.program)")
            return
        }

        if primary {
            app.home.primary(of: home.today)
        } else {
            app.home.secondary(of: home.today)
        }

        #expect(app.selectedTab == .workout)
    }
}
