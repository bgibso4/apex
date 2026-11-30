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
    @Test func homesWayToTheWorkoutTabSelectsIt() throws {
        let store = try Store(.inMemory)
        let today = try #require(Day(iso: "2026-08-20"))
        let programs = ProgramsModel(programs: Program.samples, storage: store) { today }
        let app = AppModel(home: HomeModel(programs: programs))

        app.home.openWorkout()

        #expect(app.selectedTab == .workout)
    }
}
