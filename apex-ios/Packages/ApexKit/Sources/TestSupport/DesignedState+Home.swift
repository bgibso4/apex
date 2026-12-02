import Core
import Foundation
import ScreenModels
import Store
import Training

// Home's designed states: the Home demo as it opens, its `Paused` and `Ended` switches, and its check-in's sheet. The demo's check-in
// switch is on in all three (`ckOn`), so each shows the check-in of Tuesday's session.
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
                            try Self.tuesday(in: store)
                            try store.pauseRun(on: .mockToday)
                        }
                    ),
                    recovery: SampleRecovery()))
        case .homeNoProgram:
            // The Home demo's `Ended` state: Pillars, ended on the day the mocks are drawn on, with its record, and
            // the check-in of its last session, Tuesday's, done in the demo's 32 minutes.
            let programs = ProgramsModel.samples(run: .pillars, today: .mockToday, now: .mockNow) { store in
                try Self.done(in: store, except: [.fixture("2026-08-14"), .fixture("2026-08-17")], minutes: 32)
                try store.endRun(on: .mockToday)
            }
            return AppModel(home: HomeModel(programs: programs, recovery: SampleRecovery()))
        case .homeCheckIn:
            // The demo's Rate tapped on the state it opens in: the sheet over Home, nothing picked.
            let app = Self.homeWorkoutDay.home()
            app.home.checkIn.ask()
            return app
        default:
            // The Home demo as it opens: Pillars in week 3 of 11, on the Thursday the mocks are drawn on, at its
            // clock's 7:52, with the demo's recovery and its check-in: Tuesday's session done (This week's moss 18)
            // and not yet rated.
            return AppModel(
                home: HomeModel(
                    programs: .samples(run: .pillars, today: .mockToday, now: .mockNow, workout: Self.tuesday),
                    recovery: SampleRecovery()))
        }
    }

    /// The Home demo's check-in: Tuesday's session of week 3 done at 5:30 pm in the demo's 32 minutes ("Tue’s run ·
    /// 32 min"), 37 h 50 m before the demo's clock, with no answer.
    private static func tuesday(in store: Store) throws {
        guard let start = ISO8601DateFormatter().date(from: "2026-08-18T17:30:00Z") else { return }
        try store.startWorkout(week: 3, sessionID: "upper-strength-heavy-push", at: start, in: .gmt)
        try store.finishWorkout(at: start.addingTimeInterval(32 * 60))
    }
}

extension Date {
    /// The moment the Home demo's clock reads, 7:52 on that Thursday (UTC, as the fixtures' zone is).
    fileprivate static let mockNow = Date(timeIntervalSince1970: 1_787_212_320)  // 2026-08-20T07:52:00Z
}
