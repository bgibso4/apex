import Core
import Foundation
import ScreenModels
import Store
import Training

// Home's designed states: the Home demo as it opens, its `Paused` and `Ended` switches, and its check-in's sheet. The demo's check-in
// switch is on in all three (`ckOn`), so each shows the check-in of Tuesday's run.
extension DesignedState {
    @MainActor func home() -> AppModel {
        switch self {
        case .homePaused:
            // The Home demo's `Paused` state: that run, paused that day, with the same check-in.
            return AppModel(
                home: HomeModel(
                    programs: .samples(
                        run: .pillars,
                        today: .mockToday,
                        now: .mockNow,
                        workout: { store in
                            try Self.record(in: store)
                            try store.pauseRun(on: .mockToday)
                        }
                    ),
                    recovery: SampleRecovery()))
        case .homeNoProgram:
            // The Home demo's `Ended` state: Pillars, ended on the day the mocks are drawn on, with its record and
            // the check-in of Tuesday's run.
            let programs = ProgramsModel.samples(run: .pillars, today: .mockToday, now: .mockNow) { store in
                try Self.record(in: store)
                try store.endRun(on: .mockToday)
            }
            return AppModel(home: HomeModel(programs: programs, recovery: SampleRecovery()))
        case .settingsGeneral, .settingsKilograms:
            return settings()
        case .homeCheckIn:
            // The demo's Rate tapped on the state it opens in: the sheet over Home, nothing picked.
            let app = Self.homeWorkoutDay.home()
            app.home.checkIn.ask()
            return app
        default:
            // The Home demo as it opens: Pillars in week 3 of 11, on the Thursday the mocks are drawn on, at its
            // clock's 7:52, with the demo's recovery, its record (`record(in:)`) and its check-in: Tuesday's run,
            // its Pain after not given.
            return AppModel(
                home: HomeModel(
                    programs: .samples(run: .pillars, today: .mockToday, now: .mockNow, workout: Self.record),
                    recovery: SampleRecovery()))
        }
    }

    /// The Home demo's record, as its `Ended` state has it (`done(in:except:minutes:)`): every session before the
    /// day the mocks are drawn on done but a Friday of week 2, which the demo's columns miss, and this week's
    /// Monday, which its This week draws dashed. Its check-in is the demo's run, Tuesday 18 August, 3.4 mi in 32
    /// min ("Tue’s run · 32 min · 3.4 mi"), logged on the Run tab with no Pain after: two days before the day the
    /// mocks are drawn on, so asked as "Run 2 days ago".
    private static func record(in store: Store) throws {
        try done(in: store, except: [.fixture("2026-08-14"), .fixture("2026-08-17")], minutes: 32)
        try store.saveRun(
            LoggedRun(day: .fixture("2026-08-18"), meters: Measures.meters(3.4, in: .miles), seconds: 32 * 60))
    }
}

extension Date {
    /// The moment the Home demo's clock reads, 7:52 on that Thursday (UTC, as the fixtures' zone is).
    fileprivate static let mockNow = Date(timeIntervalSince1970: 1_787_212_320)  // 2026-08-20T07:52:00Z
}
