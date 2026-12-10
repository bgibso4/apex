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
        case .settingsGeneral, .settingsKilograms, .settingsEmpty, .settingsBringOverReport:
            return settings()
        case .backupStatus, .backupRestored, .backupCopy, .backupWelcome:
            return backup()
        case .homeEvening:
            return Self.evening()
        case .homeProgramComplete:
            return Self.programComplete()
        case .homeScrolledLongName:
            return Self.longName()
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
                    programs: .samples(
                        run: .pillars, today: .mockToday, now: .mockNow, workout: { try Self.record(in: $0) }),
                    recovery: SampleRecovery()))
        }
    }

    /// Home as it opens (`homeWorkoutDay`) with WHOOP connected and nothing saved yet: the Recovery card waiting for its
    /// first number (Ben, 2026-12-10). A picture, not a designed state: the demo draws no waiting card, so it has no
    /// mock (`HomePictureTests.testRecoveryWaiting`).
    @MainActor public static func homeRecoveryWaiting() -> AppModel {
        let account = StandInAccount(.connected, hasReadings: false)
        let home = HomeModel(
            programs: .samples(run: .pillars, today: .mockToday, now: .mockNow, workout: { try Self.record(in: $0) }),
            recovery: RecoverySources.app(isDebugBuild: false, account: account))
        home.recoveryAccount = account
        return AppModel(home: home)
    }

    /// Home Explorations 13c: the demo's record, then today's Upper Strength · Heavy Pull, started at 7:02 and
    /// finished 54 minutes later with 18 sets, seen that evening. Tuesday's run has its Pain after, so no check-in
    /// asks, as 13c draws none.
    @MainActor private static func evening() -> AppModel {
        let started = Self.demosSessionStart
        let programs = ProgramsModel.samples(
            run: .pillars,
            today: .mockToday,
            now: Date(timeIntervalSince1970: 1_787_260_680)  // 2026-08-20T21:18:00Z, 13c's clock
        ) { store in
            try Self.record(in: store, runAnswered: true)
            try store.startWorkout(week: 3, sessionID: "upper-strength-heavy-pull", at: started, in: .gmt)
            // 13c's 18 sets: the session's lifts as the live demo logs them, but the Copenhagen Plank.
            var moment = started
            for (id, sets, values) in [
                ("weighted-pull-up", 4, SetValues(pounds: 45, reps: 5)),
                ("barbell-row", 4, SetValues(pounds: 165, reps: 8)),
                ("overhead-press", 3, SetValues(pounds: 95, reps: 6)),
                ("plyo-push-up", 3, SetValues(reps: 8)),
                ("hammer-curl", 4, SetValues(pounds: 30, reps: 12)),
            ] {
                for number in 1...sets {
                    moment.addTimeInterval(120)
                    try store.logSet(exerciseID: id, number: number, values: values, at: moment, in: .gmt)
                }
            }
            try store.finishWorkout(at: started.addingTimeInterval(54 * 60))
        }
        return AppModel(home: HomeModel(programs: programs, recovery: SampleRecovery()))
    }

    /// Ben's screenshot of 2026-12-04 (issue 134): Functional Athlete, the built-in program with the longest name,
    /// started the Sunday before the day the mocks are drawn on, so in week 1, with the check-in of Tuesday's run.
    @MainActor private static func longName() -> AppModel {
        let programs = ProgramsModel.samples(
            programs: Program.builtIn,
            run: ProgramRun(programID: "functional-athlete", startedOn: .fixture("2026-08-16")),
            today: .mockToday,
            now: .mockNow
        ) { store in
            try store.saveRun(
                LoggedRun(day: .fixture("2026-08-18"), meters: Measures.meters(3.4, in: .miles), seconds: 32 * 60))
        }
        return AppModel(home: HomeModel(programs: programs, recovery: SampleRecovery()))
    }

    /// Home Explorations 15a's card on 18a's Home: Pillars, eleven weeks from Aug 3, seen the Monday after (Oct 19).
    /// Five of its 55 sessions missed, so 91%. No run is logged, so no check-in asks, as 18a shows none.
    @MainActor private static func programComplete() -> AppModel {
        let monday = Day.fixture("2026-10-19")
        let now = Date(timeIntervalSince1970: 1_792_396_320)  // 2026-10-19T07:52:00Z
        // The mock's bar: weeks 2, 7 and 11 each one session short, the week-9 deload two.
        let missed = Set(["2026-08-14", "2026-09-18", "2026-09-28", "2026-09-29", "2026-10-16"].map(Day.fixture))
        let programs = ProgramsModel.samples(run: .pillars, today: monday, now: now) { store in
            try Self.done(in: store, except: missed, weeks: 1...11, before: monday)
        }
        return AppModel(home: HomeModel(programs: programs, recovery: SampleRecovery()))
    }

    /// The Home demo's record, as its `Ended` state has it (`done(in:except:minutes:)`): every session before the
    /// day the mocks are drawn on done but a Friday of week 2, which the demo's columns miss, and this week's
    /// Monday, which its This week draws dashed. Its check-in is the demo's run, Tuesday 18 August, 3.4 mi in 32
    /// min ("Tue’s run · 32 min · 3.4 mi"), logged on the Run tab with no Pain after: two days before the day the
    /// mocks are drawn on, so asked as "Run 2 days ago".
    /// `runAnswered` gives the run its Pain after, for a state whose design draws no check-in.
    private static func record(in store: Store, runAnswered: Bool = false) throws {
        try done(in: store, except: [.fixture("2026-08-14"), .fixture("2026-08-17")], minutes: 32)
        try store.saveRun(
            LoggedRun(
                day: .fixture("2026-08-18"),
                meters: Measures.meters(3.4, in: .miles),
                seconds: 32 * 60,
                painAfter: runAnswered ? 0 : nil))
    }
}

extension Date {
    /// The moment the Home demo's clock reads, 7:52 on that Thursday (UTC, as the fixtures' zone is).
    fileprivate static let mockNow = Date(timeIntervalSince1970: 1_787_212_320)  // 2026-08-20T07:52:00Z
}

// The run the Home and overview states are drawn over.
extension DesignedState {
    /// Every session of Pillars in `weeks` done on its own day, at 5:30 pm, before `today` (the day the mocks are
    /// drawn on), but those on a day of `missed`. The Home demo's `Ended` record misses two: a Friday of week 2, as
    /// the demo's columns miss one there, and this week's Monday, which its This week draws dashed beside Tuesday's
    /// moss.
    /// Each in `minutes`, with what `logging` logs in it while it is open.
    static func done(
        in store: Store,
        except missed: Set<Day> = [],
        weeks: ClosedRange<Int> = 1...3,
        before today: Day = .mockToday,
        minutes: Int = 60,
        logging: Logging = { _, _, _, _ in }
    ) throws {
        // The sample Pillars is the first of the samples (`Program.samplesWithCarry` relies on it too).
        let program = Program.samples[0]
        for week in weeks {
            for scheduled in ProgramRun.pillars.sessions(inWeek: week, of: program) {
                guard let day = scheduled.day, day < today, !missed.contains(day) else { continue }
                guard let start = ISO8601DateFormatter().date(from: "\(day.iso)T17:30:00Z") else {
                    fatalError("The fixture's start on \(day.iso) is not a moment")
                }
                try store.startWorkout(week: week, sessionID: scheduled.session.id, at: start, in: .gmt)
                try logging(store, week, scheduled.session, start)
                try store.finishWorkout(at: start.addingTimeInterval(Double(minutes) * 60))
            }
        }
    }

    /// What a workout of `done(in:)` logs while it is open: the store, its week, its session and its start.
    typealias Logging = (Store, Int, Program.Session, Date) throws -> Void
}
