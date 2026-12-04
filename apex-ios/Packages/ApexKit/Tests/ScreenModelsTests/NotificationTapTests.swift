import Core
import Foundation
import ScreenModels
import Store
import TestSupport
import Testing
import Training

/// A notification tapped (`AppModel.open`): the check-in's opens Home with its sheet open, from wherever the app was;
/// the workout's open the Workout tab.
@MainActor struct NotificationTapTests {
    private let store: Store
    private let today = Today("2026-08-20")

    init() throws {
        store = try Store(.inMemory)
    }

    private func app() -> AppModel {
        let today = today
        return AppModel(
            selectedTab: .run,
            home: HomeModel(
                programs: ProgramsModel(programs: Program.samples, storage: store) { today.day }))
    }

    @Test func theCheckInsOpensHomeWithTheSheet() throws {
        try store.saveRun(
            LoggedRun(day: try #require(Day(iso: "2026-08-19")), meters: 5_000, seconds: 30 * 60))
        let app = app()

        app.open(.painCheckIn)

        #expect(app.selectedTab == .home)
        #expect(app.home.checkIn.asking != nil)
    }

    /// From a screen pushed over Home, Home itself: the sheet is Home's.
    @Test func theCheckInsEmptiesHomesPath() throws {
        try store.saveRun(
            LoggedRun(day: try #require(Day(iso: "2026-08-19")), meters: 5_000, seconds: 30 * 60))
        let app = app()
        app.home.openSettings()

        app.open(.painCheckIn)

        #expect(app.home.path.isEmpty)
        #expect(app.home.checkIn.asking != nil)
    }

    @Test func aCheckInNoLongerDueOpensHomeAlone() {
        let app = app()

        app.open(.painCheckIn)

        #expect(app.selectedTab == .home)
        #expect(app.home.checkIn.asking == nil)
    }

    @Test func theWorkoutsOpenTheWorkout() {
        for kind in [Notice.Kind.longWorkout, .restOver] {
            let app = app()

            app.open(kind)

            #expect(app.selectedTab == .workout)
        }
    }
}
