import Core
import Foundation
import ScreenModels
import Store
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
    case liveSetEditor = "live.setEditor"
    case liveRPE = "live.rpe"
    case livePrompt = "live.prompt"
    case liveAllLogged = "live.allLogged"
    case liveTimed = "live.timed"
    case liveTimeEditor = "live.timeEditor"
    case liveComplete = "live.complete"
    case liveSkip = "live.skip"
    case sessionRead = "session.read"
    case sessionEdit = "session.edit"
    case historyList = "history.list"
    case calendarToday = "calendar.today"
    case calendarOtherMonth = "calendar.otherMonth"
    case historyFilter = "history.filter"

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
            // The Home demo's `Ended` state: Pillars, ended on the day the mocks are drawn on, with its record.
            let programs = ProgramsModel.samples(run: .pillars, today: .mockToday) { store in
                try Self.done(in: store, except: [.fixture("2026-08-14"), .fixture("2026-08-17")])
                try store.endRun(on: .mockToday)
            }
            return AppModel(home: HomeModel(programs: programs, recovery: SampleRecovery()))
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
        case .liveWarmUp, .liveExercises, .livePostWorkout, .liveSetEditor, .liveRPE, .livePrompt, .liveAllLogged,
            .liveTimed, .liveTimeEditor, .liveComplete, .liveSkip, .sessionRead, .sessionEdit:
            return liveWorkout()
        case .historyList, .historyFilter, .calendarToday, .calendarOtherMonth: return fromHistorySample()
        }
    }

    /// The live workout demo as it opens (design/export/app/live.dc.html): today's Upper Strength · Heavy Pull,
    /// started 4:22 ago, Weighted Pull-up done and Barbell Row open with set 1 ready at 165 lb, on the part the
    /// state's mock shows. The same session a week before is done, so the cards say what was done last time, as
    /// the demo's do. The demo's jumps (Set editor, Effort slider, the "Go to 170 lb?" prompt, Every set logged) go on from there. Its Timed sets
    /// switch on "Suitcase Carry, 0:45" adds the carry after Hammer Curl (`Program.samplesWithCarry`): open on its
    /// first set (Timed sets), or its first two logged with the time editor on set 1 (Time editor). Its Workout
    /// complete is every set logged, rated as the demo rates them, and finished 1 h 23 m after a start at 7:02. Its Skip
    /// sheet is Finish workout tapped on the workout as it opens. Session detail's read page (the Session Detail
    /// Demo's) is that workout, finished, with the demo's notes, opened from its History row with the sample recovery as
    /// That day; its edit page is ••• › Edit session there.
    @MainActor private func liveWorkout() -> AppModel {
        let isTimed = self == .liveTimed || self == .liveTimeEditor
        let isComplete = self == .liveComplete || self == .sessionRead || self == .sessionEdit
        let started =
            isComplete
            ? Date(timeIntervalSince1970: 1_787_209_320)  // 2026-08-20T07:02:00Z
            : Date(timeIntervalSince1970: 1_787_234_400)  // 2026-08-20T14:00:00Z
        let programs = ProgramsModel.samples(
            programs: isTimed ? Program.samplesWithCarry : Program.samples,
            run: .pillars,
            maxes: Program.overviewSampleMaxes,
            today: .mockToday,
            now: started.addingTimeInterval(isComplete ? 83 * 60 : 4 * 60 + 22)
        ) { store in
            try Self.lastWeek(in: store, before: started)
            try store.startWorkout(week: 3, sessionID: "upper-strength-heavy-pull", at: started, in: .gmt)
            var moment = started
            func log(_ id: String, _ sets: ClosedRange<Int>, _ values: SetValues) throws {
                for number in sets {
                    moment.addTimeInterval(50)
                    try store.logSet(exerciseID: id, number: number, values: values, at: moment, in: .gmt)
                }
            }
            try log("weighted-pull-up", 1...4, SetValues(pounds: 45, reps: 5))
            try store.saveSets(exerciseID: "barbell-row", [1: SetValues(pounds: 165, reps: 8)])
            if self == .liveTimeEditor {
                // The demo's time editor: set 1 logged at 0:52, set 2 at 0:45, with no rest running.
                try log("suitcase-carry", 1...1, SetValues(pounds: 70, seconds: 52))
                try log("suitcase-carry", 2...2, SetValues(pounds: 70, seconds: 45))
                try store.skipRest()
            }
            guard self == .liveRPE || self == .livePrompt || self == .liveAllLogged || isComplete else { return }
            try log("barbell-row", 1...4, SetValues(pounds: 165, reps: 8))
            // The demo's "Go to 170 lb?" prompt is Barbell Row rated 6: felt easy, under its cap of 8.
            try store.rate(exerciseID: "barbell-row", rpe: self == .livePrompt ? 6 : 8)
            // The demo's Effort slider and Every set logged are drawn with no rest running.
            guard self == .liveAllLogged || isComplete else { return try store.skipRest() }
            try log("overhead-press", 1...3, SetValues(pounds: 95, reps: 6))
            for round in 1...3 {
                try log("plyo-push-up", round...round, SetValues(reps: 8))
                try log("copenhagen-plank", round...round, SetValues(seconds: 30))
            }
            try store.rate(exerciseID: "plyo-push-up", rpe: 7)
            try store.rate(exerciseID: "copenhagen-plank", rpe: 8)
            try log("hammer-curl", 1...4, SetValues(pounds: 30, reps: 12))
            try store.skipRest()
            if isComplete { try Self.rateAsTheDemo(in: store) }
        }
        let isSession = self == .sessionRead || self == .sessionEdit
        let app = AppModel(home: HomeModel(programs: programs, recovery: isSession ? SampleRecovery() : nil))
        guard let live = app.workout.live else { fatalError("The fixture workout did not open") }
        show(on: live)
        if isSession { openSession(in: app) }
        return app
    }

    /// The workout finished and Done, then its History row tapped from Home.
    @MainActor private func openSession(in app: AppModel) {
        app.workout.done()
        app.selectedTab = .home
        app.home.openHistory()
        guard case .history(let history) = app.home.path.last, case .groups(let groups) = history.content,
            let row = groups.first?.cards.first?.rows.first
        else { fatalError("The fixture workout is not in History") }
        history.open(row)
        guard case .sessionDetail(let detail) = app.home.path.last else { fatalError("Session detail did not open") }
        Self.writeTheDemosNotes(on: detail)
        if self == .sessionEdit { detail.startEditing() }
    }

    /// The demo's notes (`app/session.dc.html`), written as Edit session writes them: the workout's, Weighted
    /// Pull-up's and Overhead Press's.
    @MainActor private static func writeTheDemosNotes(on detail: SessionDetailModel) {
        detail.startEditing()
        detail.draft?.notes[nil] = "Left shoulder a bit tight on pull-ups. Gym was busy, rested longer between rows."
        detail.draft?.notes["weighted-pull-up"] = "Grip gave out on the last set. Chalk next time."
        detail.draft?.notes["overhead-press"] = "Belt on for all three."
        detail.save()
        guard detail.draft == nil, detail.failure == nil else { fatalError("The fixture's notes were not saved") }
    }

    /// The demo's Avg RPE on Workout complete, 8.0: Weighted Pull-up 9, Overhead Press 8 and Hammer Curl 8, beside
    /// Barbell Row 8, Plyo Push-up 7 and Copenhagen Plank 8.
    private static func rateAsTheDemo(in store: Store) throws {
        for (id, rpe) in [("weighted-pull-up", 9), ("overhead-press", 8), ("hammer-curl", 8)] {
            try store.rate(exerciseID: id, rpe: rpe)
        }
    }

    /// Every session of Pillars done on its own day, at 5:30 pm, before the day the mocks are drawn on, but those
    /// on a day of `missed`. The Home demo's `Ended` record misses two: a Friday of week 2, as the demo's columns
    /// miss one there, and this week's Monday, which its This week draws dashed beside Tuesday's moss.
    private static func done(in store: Store, except missed: Set<Day> = []) throws {
        // The sample Pillars is the first of the samples (`Program.samplesWithCarry` relies on it too).
        let program = Program.samples[0]
        for week in 1...3 {
            for scheduled in ProgramRun.pillars.sessions(inWeek: week, of: program) {
                guard let day = scheduled.day, day < .mockToday, !missed.contains(day) else { continue }
                guard let start = ISO8601DateFormatter().date(from: "\(day.iso)T17:30:00Z") else { continue }
                try store.startWorkout(week: week, sessionID: scheduled.session.id, at: start, in: .gmt)
                try store.finishWorkout(at: start.addingTimeInterval(3600))
            }
        }
    }

    /// The same session the week before, done: what the demo's cards say under their targets ("Last 160 lb × 8 ·
    /// 8 · 8 · 8 · RPE 8", "Last 8 · 8 · 7 · RPE 7", "Last 0:30 · 0:30 · 0:25"), and what today's PRs beat.
    private static func lastWeek(in store: Store, before start: Date) throws {
        let then = start.addingTimeInterval(-7 * 86_400)
        try store.startWorkout(week: 2, sessionID: "upper-strength-heavy-pull", at: then, in: .gmt)
        let sets: [(String, [SetValues])] = [
            ("barbell-row", Array(repeating: SetValues(pounds: 160, reps: 8), count: 4)),
            // So today's 45 × 5 is the demo's PR, "5-rep record · 45 lb": heavier for five reps than any set
            // before, under 42.5 × 8's est. 1RM (plan 2026-12-01-workout-finishing, rule 6).
            ("weighted-pull-up", Array(repeating: SetValues(pounds: 42.5, reps: 8), count: 4)),
            ("plyo-push-up", [SetValues(reps: 8), SetValues(reps: 8), SetValues(reps: 7)]),
            ("copenhagen-plank", [SetValues(seconds: 30), SetValues(seconds: 30), SetValues(seconds: 25)]),
            // The live demo's timed card: "Last 70 lb × 0:45 · 0:45 · 0:38". A session without the carry never
            // reads it.
            (
                "suitcase-carry",
                [
                    SetValues(pounds: 70, seconds: 45), SetValues(pounds: 70, seconds: 45),
                    SetValues(pounds: 70, seconds: 38),
                ]
            ),
        ]
        for (id, values) in sets {
            for (index, set) in values.enumerated() {
                try store.logSet(
                    exerciseID: id, number: index + 1, values: set, at: then.addingTimeInterval(60), in: .gmt)
            }
        }
        try store.rate(exerciseID: "barbell-row", rpe: 8)
        try store.rate(exerciseID: "plyo-push-up", rpe: 7)
        try store.finishWorkout(at: then.addingTimeInterval(3600))
    }
}

// The other screens' states: the Workout tab at rest, and a program's two screens.
extension DesignedState {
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
                run: .pillars, pausedOn: pausedOn, maxes: Program.overviewSampleMaxes, today: .mockToday
            ) { store in
                // Every session before today done, as the demo checks each one (Ben, 2026-12-01: the check is
                // for a session done).
                try Self.done(in: store)
            })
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

extension DesignedState {
    /// What the state's mock shows of the live workout: its part, and the card or sheet it has open; for Workout
    /// complete, Finish.
    @MainActor private func show(on live: LiveWorkoutModel) {
        switch self {
        case .liveExercises, .liveAllLogged: live.show(.exercises)
        case .livePostWorkout: live.show(.postWorkout)
        case .liveSetEditor:
            live.show(.exercises)
            live.edit("barbell-row", set: 1)
        case .liveTimed:
            live.show(.exercises)
            live.open("suitcase-carry")
        case .liveTimeEditor:
            live.show(.exercises)
            live.open("suitcase-carry")
            live.edit("suitcase-carry", set: 1)
        case .liveRPE, .livePrompt:
            // The demo's Effort slider: Barbell Row rated and still open, before the slider is let go; its prompt
            // jump, rated 6 and asking.
            live.show(.exercises)
            live.open("barbell-row")
        case .liveComplete, .sessionRead, .sessionEdit: live.confirmFinish()
        case .liveSkip:
            // The demo's Skip sheet: Finish workout on the last part, with five exercises not logged.
            live.show(.postWorkout)
            live.askToFinish()
        default: break
        }
    }
}
