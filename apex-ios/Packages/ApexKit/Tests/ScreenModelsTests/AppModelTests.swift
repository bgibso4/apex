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
        let app = AppModel(home: HomeModel(programs: programs, lastEnded: nil, calendar: .current))
        #expect(app.home.program == .loaded(.none(eyebrow: nil)))

        try store.startRun(of: "summit", on: today)
        app.refresh()

        guard case .loaded(.active(let card)) = app.home.program else {
            Issue.record("Home still shows what it read before: \(app.home.program)")
            return
        }
        #expect(card.name == "Summit")
    }
}
