import Core
import Foundation
import ScreenModels
import Training

/// The Swift side of the state catalog: every state Ben designed, by the name `design/states.json` gives it.
/// One case drives the state's picture test, its preview and `make run STATE=`.
public enum DesignedState: String, CaseIterable, Sendable {
    case homeWorkoutDay = "home.workoutDay"
    case homeNoProgram = "home.noProgram"
    case homePaused = "home.paused"
    case programsActive = "programs.active"
    case previewWeeks = "preview.weeks"
    case previewProgression = "preview.progression"
    case previewLift = "preview.lift"
    case previewBlock = "preview.block"
    case overviewWeeks = "overview.weeks"
    case overviewProgression = "overview.progression"
    case overviewLift = "overview.lift"
    case overviewBlock = "overview.block"
    case overviewPaused = "overview.paused"
    case overviewSchedule = "overview.schedule"
    case sessionPreview = "session.preview"
    case workoutToday = "workout.today"
    case workoutOtherDay = "workout.otherDay"
    case workoutRestDay = "workout.restDay"
    case workoutNoProgram = "workout.noProgram"
    case liveWarmUp = "live.warmUp"
    case liveExercises = "live.exercises"
    case livePostWorkout = "live.postWorkout"

    /// The screen the state belongs to: the part of its name before the dot.
    public var screen: String { String(rawValue.prefix { $0 != "." }) }

    /// What to say when a state is asked for by a name that is not one.
    public static func unknownMessage(for name: String) -> String {
        "Unknown state \(name). Known states: \(allCases.map(\.rawValue).joined(separator: ", "))"
    }

    /// The app as the state's mock shows it.
    @MainActor public func appModel() -> AppModel {
        switch self {
        case .homeWorkoutDay:
            // The Home demo as it opens: Pillars in week 3 of 11, on the Thursday the mocks are drawn on, with the
            // demo's recovery.
            return AppModel(
                home: HomeModel(programs: .samples(run: .pillars, today: .mockToday), recovery: SampleRecovery()))
        case .homePaused:
            // The Home demo's `Paused` state: that run, paused that day.
            return AppModel(
                home: HomeModel(
                    programs: .samples(run: .pillars, pausedOn: .mockToday, today: .mockToday),
                    recovery: SampleRecovery()))
        case .homeNoProgram:
            // The Home demo's `Ended` state: Pillars, ended on the day the mocks are drawn on.
            return AppModel(
                home: HomeModel(
                    programs: .samples(run: .pillars, endedOn: .mockToday, today: .mockToday),
                    recovery: SampleRecovery()))
        case .programsActive:
            // The Library demo: Pillars in week 3 of 11, pushed over Home.
            return AppModel(
                home: HomeModel(
                    programs: .samples(run: .pillars, today: .mockToday),
                    path: [.programs]
                )
            )
        case .previewWeeks, .previewProgression, .previewLift, .previewBlock:
            return summitPreview(arrange)
        case .overviewWeeks, .overviewProgression, .overviewLift, .overviewBlock, .overviewSchedule, .sessionPreview:
            return pillarsOverview(arrange)
        case .overviewPaused:
            // The overview demo after ••• › Pause program › Pause Program: paused on the day the mocks are drawn.
            return pillarsOverview(pausedOn: .mockToday, arrange)
        case .workoutToday, .workoutOtherDay, .workoutRestDay, .workoutNoProgram:
            return workoutTab()
        case .liveWarmUp, .liveExercises, .livePostWorkout:
            return liveWorkout()
        }
    }

    /// The live workout demo as it opens (design/export/app/live.dc.html): today's Upper Strength · Heavy Pull,
    /// started 4:22 ago, Weighted Pull-up done and Barbell Row open with set 1 ready at 165 lb, on the part the
    /// state's mock shows.
    @MainActor private func liveWorkout() -> AppModel {
        let started = Date(timeIntervalSince1970: 1_787_234_400)  // 2026-08-20T14:00:00Z
        let programs = ProgramsModel.samples(
            run: .pillars,
            maxes: Program.overviewSampleMaxes,
            today: .mockToday,
            now: started.addingTimeInterval(4 * 60 + 22)
        ) { store in
            try store.startWorkout(week: 3, sessionID: "upper-strength-heavy-pull", at: started, in: .gmt)
            for number in 1...4 {
                try store.logSet(
                    exerciseID: "weighted-pull-up",
                    number: number,
                    values: SetValues(pounds: 45, reps: 5),
                    at: started.addingTimeInterval(Double(number) * 50),
                    in: .gmt
                )
            }
            try store.saveSet(exerciseID: "barbell-row", number: 1, values: SetValues(pounds: 165, reps: 8))
        }
        let app = AppModel(home: HomeModel(programs: programs))
        guard let live = app.workout.live else { fatalError("The fixture workout did not open") }
        switch self {
        case .liveExercises: live.show(.exercises)
        case .livePostWorkout: live.show(.postWorkout)
        default: break
        }
        return app
    }

    /// The Workout demo: the Workout tab, with Pillars in week 3 of 11 and the overview demo's est. 1RMs stored,
    /// so a main lift's row plans its weight.
    @MainActor private func workoutTab() -> AppModel {
        switch self {
        case .workoutNoProgram:
            // The demo's `No program` switch: Pillars, ended on the day the mocks are drawn on.
            return AppModel(
                selectedTab: .workout,
                home: HomeModel(programs: .samples(run: .pillars, endedOn: .mockToday, today: .mockToday)))
        case .workoutRestDay:
            // The demo's `Rest day today` switch: the Wednesday before the day the mocks are drawn on.
            return pillarsWorkout(today: .mockRestDay)
        case .workoutOtherDay:
            // The demo after a tap on F: Friday, the day after the mocks' day.
            let app = pillarsWorkout(today: .mockToday)
            app.workout.pick(Day.mockToday.adding(days: 1))
            return app
        default:
            // The demo as it opens: Thursday, today's session.
            return pillarsWorkout(today: .mockToday)
        }
    }

    @MainActor private func pillarsWorkout(today: Day) -> AppModel {
        AppModel(
            selectedTab: .workout,
            home: HomeModel(programs: .samples(run: .pillars, maxes: Program.overviewSampleMaxes, today: today)))
    }

    /// Puts Summit's preview where this state's mock has it: on its tab, with its sheet open.
    @MainActor private func arrange(_ preview: ProgramPreviewModel) {
        switch self {
        case .previewProgression:
            preview.content.tab = .progression
        case .previewLift:
            preview.content.tab = .progression
            preview.content.open(lift: "back-squat")
        case .previewBlock:
            preview.content.tab = .progression
            preview.content.open(block: 0)
        default:
            break
        }
    }

    /// Puts Pillars' overview where this state's mock has it: on its tab, with its sheet open.
    @MainActor private func arrange(_ overview: ProgramOverviewModel) {
        switch self {
        case .overviewProgression:
            overview.content.tab = .progression
        case .overviewLift:
            overview.content.tab = .progression
            overview.content.open(lift: "back-squat")
        case .overviewBlock:
            // Strength, a block ahead: the block the run is in would show So far, which waits for logged sessions.
            overview.content.tab = .progression
            overview.content.open(block: 1)
        case .overviewSchedule:
            // The overview demo after ••• › Change schedule: the sheet, on the day the run's weeks open on.
            overview.changeSchedule()
        case .sessionPreview:
            // The Calendar demo's preview of today's session (calendar-decisions 8a), which a session's row in
            // the overview opens too: Thursday's, the third session of week 3.
            overview.content.open(session: SessionLine.ID(week: 3, index: 2))
        default:
            break
        }
    }

    /// The overview demo: Pillars in week 3 of 11, opened from Home's card, and the demo's est. 1RMs stored.
    /// `pausedOn` is the day the run was paused, for the demo's paused state. `arrange` puts the overview where
    /// the state's mock has it.
    @MainActor private func pillarsOverview(
        pausedOn: Day? = nil, _ arrange: (ProgramOverviewModel) -> Void
    ) -> AppModel {
        let home = HomeModel(
            programs: .samples(
                run: .pillars, pausedOn: pausedOn, maxes: Program.overviewSampleMaxes, today: .mockToday))
        home.openOverview()
        guard case .overview(let overview) = home.path.last else {
            fatalError("The fixture overview of Pillars did not open: \(home.path)")
        }
        arrange(overview)
        return AppModel(home: home)
    }

    /// The preview demo: Summit, opened from Programs with no program active, and the demo's est. 1RMs stored.
    /// `arrange` puts the preview where the state's mock has it.
    @MainActor private func summitPreview(_ arrange: (ProgramPreviewModel) -> Void) -> AppModel {
        let home = HomeModel(
            programs: .samples(maxes: Program.sampleMaxes, today: .mockToday),
            path: [.programs]
        )
        home.open(program: "summit")
        guard case .preview(let preview) = home.path.last else {
            fatalError("The fixture preview of Summit did not open: \(home.path)")
        }
        arrange(preview)
        return AppModel(home: home)
    }
}

extension ProgramRun {
    /// The demos' run: Pillars from Monday 2026-08-03.
    fileprivate static let pillars = ProgramRun(programID: "pillars", startedOn: .fixture("2026-08-03"))
}

extension Day {
    /// The day the mocks are drawn on: Thursday 2026-08-20.
    fileprivate static let mockToday = Day.fixture("2026-08-20")
    /// The day the Workout demo's rest day is drawn on: Wednesday 2026-08-19.
    fileprivate static let mockRestDay = Day.fixture("2026-08-19")
}
