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
    case homeCheckIn = "home.checkIn"
    case homeEvening = "home.evening"
    case homeProgramComplete = "home.programComplete"
    /// Not a demo of its own (issue 134): Ben's screenshot of 2026-12-04, the Home demo with his longest program's
    /// name, scrolled until the bar shows the small wordmark and its line. Compared with the demo by eye.
    case homeScrolledLongName = "home.scrolledLongName"
    case programsActive = "programs.active"
    case previewWeeks = "preview.weeks"
    case previewProgression = "preview.progression"
    case previewLift = "preview.lift"
    case previewBlock = "preview.block"
    case previewStartAsks = "preview.startAsks"
    case overviewWeeks = "overview.weeks"
    case overviewProgression = "overview.progression"
    /// Progression in kilograms (units plan, U3): its mock is the lb page, its words checked on the Mac.
    case overviewProgressionKilograms = "overview.progressionKilograms"
    case overviewLift = "overview.lift"
    case overviewBlock = "overview.block"
    case overviewAccessories = "overview.accessories"
    case overviewPaused = "overview.paused"
    case overviewSchedule = "overview.schedule"
    case sessionPreview = "session.preview"
    case workoutToday = "workout.today"
    case workoutOtherDay = "workout.otherDay"
    case workoutRestDay = "workout.restDay"
    case workoutNoProgram = "workout.noProgram"
    case liveWarmUp = "live.warmUp"
    /// The Warm-up tab with the Ankle Protocol's steps open under it.
    case liveWarmUpSteps = "live.warmUpSteps"
    case liveExercises = "live.exercises"
    case livePostWorkout = "live.postWorkout"
    case liveSetEditor = "live.setEditor"
    /// `live.setEditor` with the Weight setting at kilograms: its wheel, field and caption in kg; its mock is
    /// `live.setEditor`'s, in pounds.
    case liveSetEditorKilograms = "live.setEditorKilograms"
    case liveRPE = "live.rpe"
    case livePrompt = "live.prompt"
    case liveKilograms = "live.kilograms"
    case liveAllLogged = "live.allLogged"
    /// ••• › Edit sets on Barbell Row with two sets logged (plan 2026-12-03-edit-sets). Mock D
    /// (`docs/decisions/2026-12-03-add-set/`) is no demo page: its `states.json` row reaches the live demo's
    /// Exercises, and the picture is compared by eye with D's.
    case liveEditSets = "live.editSets"
    case liveTimed = "live.timed"
    case liveTimeEditor = "live.timeEditor"
    case liveFailure = "live.failure"
    case liveComplete = "live.complete"
    case liveCompleteKilograms = "live.completeKilograms"
    case liveSkip = "live.skip"
    /// ••• › Add exercise as it opens: Recent, every exercise, those already in today's workout last.
    case liveAdd = "live.add"
    /// Add exercise with Lat Pulldown picked: "3 sets of 10 at 120 lb, from last time", Do it next and Add to end.
    case liveAddPicked = "live.addPicked"
    /// Add exercise's Filter, a page pushed inside its sheet: the rollers, the Sort and Reset. Its mock is the demo's
    /// Filter sheet over the Add sheet, which Ben ruled out (2026-12-03, "no sheet on a sheet"; issue 316): the page
    /// is compared with it by eye.
    case liveAddFilter = "live.addFilter"
    case sessionRead = "session.read"
    /// `session.read` with the Weight setting at kilograms (README "Units"): its mock is `session.read`'s, in pounds.
    case sessionReadKilograms = "session.readKilograms"
    case sessionEdit = "session.edit"
    /// `session.edit` with the Weight setting at kilograms: its mock is `session.edit`'s, in pounds.
    case sessionEditKilograms = "session.editKilograms"
    case historyList = "history.list"
    case calendarToday = "calendar.today"
    case calendarOtherMonth = "calendar.otherMonth"
    case calendarDone = "calendar.done"
    case calendarTwoSessions = "calendar.twoSessions"
    case calendarMissed = "calendar.missed"
    case calendarUpcoming = "calendar.upcoming"
    case calendarRest = "calendar.rest"
    case calendarRunDay = "calendar.runDay"
    case calendarRestRun = "calendar.restRun"
    /// Not a demo of its own (issue 234): the Missed demo's day after its run ended, drawn beside that mock.
    case calendarEndedRun = "calendar.endedRun"
    case settingsGeneral = "settings.general"
    case settingsKilograms = "settings.kilograms"
    /// Not a demo of its own (Ben's pick 8, 2026-12-04): APEX holding no record, so Backup offers Bring over old
    /// records, drawn beside the Settings demo, which has no such row.
    case settingsEmpty = "settings.empty"
    /// No demo draws it: what Bring over old records brought over, pushed over Settings, drawn beside the Settings
    /// demo it is reached from.
    case settingsBringOverReport = "settings.bringOverReport"
    case historyFilter = "history.filter"
    case summaryFinished = "summary.finished"
    case summaryEnded = "summary.ended"
    case summaryRecordsExpanded = "summary.recordsExpanded"
    case summaryKilograms = "summary.kilograms"
    /// Not in the export (issue 285): fix1's mocks of a past run's summary, with Replay the story, and its story.
    case summaryPastRun = "summary.pastRun"
    case summaryEndedEarlyReplay = "summary.endedEarlyReplay"
    case reviewProgram = "review.program"
    case reviewShowedUp = "review.showedUp"
    case reviewStronger = "review.stronger"
    case reviewRecords = "review.records"
    case reviewRecordsMore = "review.recordsMore"
    case reviewExtraWork = "review.extraWork"
    case reviewEnd = "review.end"
    case reviewReplay = "review.replay"
    case reviewEndedEarly = "review.endedEarly"
    case progressSixMonths = "progress.sixMonths"
    case progressProgram = "progress.program"
    case progressYear = "progress.year"
    case progressAll = "progress.all"
    case progressRecordsOpen = "progress.recordsOpen"
    case progressKilograms = "progress.kilograms"
    /// Not in the export (issue 285): fix1's mocks of the Past programs section at the tab's foot, scrolled there.
    case progressPastPrograms = "progress.pastPrograms"
    case progressPastProgramsEmpty = "progress.pastProgramsEmpty"
    /// Not in the export (issue 285): fix1's mock of the Past programs page.
    case pastProgramsList = "pastPrograms.list"
    case exercisesList = "exercises.list"
    case exercisesFilter = "exercises.filter"
    case exercisesNewMatches = "exercises.newMatches"
    case exerciseMain = "exercise.main"
    case exerciseWhatIs = "exercise.whatIs"
    case exerciseAccessory = "exercise.accessory"
    case exerciseLongName = "exercise.longName"
    case exerciseEdit = "exercise.edit"
    case exerciseSetMax = "exercise.setMax"
    case exerciseSetByHand = "exercise.setByHand"
    case exerciseArchiveAsk = "exercise.archiveAsk"
    case exerciseAddLink = "exercise.addLink"
    case exerciseKilograms = "exercise.kilograms"
    case exercisesArchived = "exercises.archived"
    case runTab = "run.tab"
    case runDetail = "run.detail"
    case runLog = "run.log"
    case runLogPast = "run.logPast"
    case runEdit = "run.edit"
    case runRuns = "run.runs"
    case runTrends = "run.trends"

    /// The screen the state belongs to: the part of its name before the dot.
    public var screen: String { String(rawValue.prefix { $0 != "." }) }

    /// What to say when a state is asked for by a name that is not one.
    public static func unknownMessage(for name: String) -> String {
        "Unknown state \(name). Known states: \(allCases.map(\.rawValue).joined(separator: ", "))"
    }

    /// The app as the state's mock shows it.
    @MainActor public func appModel() -> AppModel {
        switch self {
        case .homeWorkoutDay, .homePaused, .homeNoProgram, .homeCheckIn, .homeEvening, .homeProgramComplete,
            .homeScrolledLongName, .settingsGeneral, .settingsKilograms, .settingsEmpty, .settingsBringOverReport:
            // Settings is pushed over Home.
            return home()
        case .programsActive:
            // The Library demo: Pillars in week 3 of 11, pushed over Home.
            return AppModel(
                home: HomeModel(
                    programs: .samples(run: .pillars, today: .mockToday),
                    path: [.programs]
                )
            )
        case .previewWeeks, .previewProgression, .previewLift, .previewBlock, .previewStartAsks:
            return summitPreview(arrange)
        case .overviewWeeks, .overviewProgression, .overviewProgressionKilograms, .overviewLift, .overviewBlock,
            .overviewAccessories, .overviewSchedule, .sessionPreview, .overviewPaused:
            // Paused: the overview demo after ••• › Pause program › Pause Program, on the day the mocks are drawn.
            return pillarsOverview(pausedOn: self == .overviewPaused ? .mockToday : nil, arrange)
        case .workoutToday, .workoutOtherDay, .workoutRestDay, .workoutNoProgram:
            return workoutTab()
        case .liveWarmUp, .liveWarmUpSteps, .liveExercises, .livePostWorkout, .liveSetEditor, .liveRPE, .livePrompt,
            .liveAllLogged,
            .liveTimed, .liveTimeEditor, .liveFailure, .liveComplete, .liveSkip, .sessionRead, .sessionReadKilograms,
            .sessionEdit, .liveKilograms, .liveCompleteKilograms, .liveSetEditorKilograms, .sessionEditKilograms,
            .liveEditSets, .liveAdd, .liveAddPicked, .liveAddFilter:
            return liveWorkout()
        case .historyList, .historyFilter, .calendarToday, .calendarOtherMonth, .calendarDone, .calendarTwoSessions,
            .calendarMissed, .calendarUpcoming, .calendarRest, .calendarRunDay, .calendarRestRun, .calendarEndedRun:
            return fromHistorySample()
        case .summaryFinished, .summaryEnded, .summaryRecordsExpanded, .summaryKilograms, .summaryPastRun,
            .summaryEndedEarlyReplay, .reviewProgram, .reviewShowedUp, .reviewStronger, .reviewRecords,
            .reviewRecordsMore, .reviewExtraWork, .reviewEnd, .reviewReplay, .reviewEndedEarly:
            // A past run's summary and its replayed story have a sample of their own.
            return isReplayed ? replayed() : reviewFrame.map { review(at: $0) } ?? summary()
        case .progressSixMonths, .progressProgram, .progressYear, .progressAll, .progressRecordsOpen,
            .progressKilograms, .exerciseKilograms, .exercisesList,
            .exercisesFilter, .exercisesNewMatches, .exerciseMain, .exerciseWhatIs, .exerciseAccessory,
            .exerciseLongName, .exerciseEdit, .exerciseSetMax, .exerciseSetByHand, .exerciseArchiveAsk,
            .exerciseAddLink, .exercisesArchived, .progressPastPrograms, .progressPastProgramsEmpty,
            .pastProgramsList:
            // Past programs have a sample of their own.
            return isPastPrograms ? pastPrograms() : progress()
        case .runTab, .runDetail, .runLog, .runLogPast, .runEdit, .runRuns, .runTrends:
            return runTab()
        }
    }

    /// The live workout demo as it opens (design/export/app/live.dc.html): today's Upper Strength · Heavy Pull,
    /// started 4:22 ago, Weighted Pull-up done and Barbell Row open with set 1 ready at 165 lb, on the part the
    /// state's mock shows. The same session a week before is done, so the cards say what was done last time, as
    /// the demo's do. The demo's jumps (Set editor, Effort slider, the "Go to 170 lb?" prompt, Every set logged) go on from there. Its Timed sets
    /// switch on "Suitcase Carry, 0:45" adds the carry after Hammer Curl (`Program.samplesWithCarry`): open on its
    /// first set (Timed sets), or its first two logged with the time editor on set 1 (Time editor); on "Plank, to
    /// failure" it adds a Plank to failure there instead (`Program.samplesWithFailure`), open on its first set. Its Workout
    /// complete is every set logged, rated as the demo rates them, and finished 1 h 23 m after a start at 7:02. Its Skip
    /// sheet is Finish workout tapped on the workout as it opens. Session detail's read page (the Session Detail
    /// Demo's) is that workout, finished, with the demo's notes, opened from its History row with the sample recovery as
    /// That day; its edit page is ••• › Edit session there. Its read page and edit page in kilograms,
    /// its set editor (`live.setEditorKilograms`), its prompt (`live.kilograms`) and its Workout complete in kilograms
    /// are the same with the Weight setting at kg.
    /// The programs the live demo's switches draw: the carry (Timed sets, Time editor), the Plank to failure.
    private var livePrograms: [Program] {
        switch self {
        case .liveTimed, .liveTimeEditor: Program.samplesWithCarry
        case .liveFailure: Program.samplesWithFailure
        default: Program.samples
        }
    }

    /// The live demo's prompt jump, in pounds or kilograms: Barbell Row rated 6 and asking.
    private var isPrompt: Bool { self == .livePrompt || self == .liveKilograms }

    /// A live or Session detail state drawn with the Weight setting at kg.
    var isKilograms: Bool {
        [.sessionReadKilograms, .liveKilograms, .liveCompleteKilograms, .liveSetEditorKilograms, .sessionEditKilograms]
            .contains(self)
    }

    /// A Session detail state: the live demo's workout finished, then opened from History.
    private var isSession: Bool {
        [.sessionRead, .sessionReadKilograms, .sessionEdit, .sessionEditKilograms].contains(self)
    }

    /// A state drawn after Finish: Workout complete, or Session detail.
    private var isComplete: Bool { self == .liveComplete || self == .liveCompleteKilograms || isSession }

    @MainActor private func liveWorkout() -> AppModel {
        let started =
            isComplete
            ? Self.demosSessionStart
            : Date(timeIntervalSince1970: 1_787_234_400)  // 2026-08-20T14:00:00Z
        let programs = ProgramsModel.samples(
            programs: livePrograms,
            run: .pillars,
            maxes: Program.overviewSampleMaxes,
            today: .mockToday,
            now: started.addingTimeInterval(isComplete ? 83 * 60 : 4 * 60 + 22)
        ) { store in
            try setUp(store, isSession: isSession)
            try Self.lastWeek(in: store, before: started)
            if isAddExercise { try Self.otherLifts(in: store, before: started) }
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
            if self == .liveEditSets { try log("barbell-row", 1...2, SetValues(pounds: 165, reps: 8)) }
            guard self == .liveRPE || isPrompt || self == .liveAllLogged || isComplete else { return }
            try log("barbell-row", 1...4, SetValues(pounds: 165, reps: 8))
            // The demo's "Go to 170 lb?" prompt is Barbell Row rated 6: felt easy, under its cap of 8.
            try store.rate(exerciseID: "barbell-row", rpe: isPrompt ? 6 : 8)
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
        let app = AppModel(home: HomeModel(programs: programs, recovery: isSession ? SampleRecovery() : nil))
        guard let live = app.workout.live else { fatalError("The fixture workout did not open") }
        show(on: live)
        if isSession { openSession(in: app) }
        return app
    }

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
        // e4a: Start tapped with Overhead Press's est. 1RM missing, the mock's 135 typed.
        case .previewStartAsks:
            preview.start()
            preview.asking?.draft = "135"
        default:
            break
        }
    }

    /// The preview demo: Summit, opened from Programs with no program active, and the demo's est. 1RMs stored.
    /// `arrange` puts the preview where the state's mock has it.
    @MainActor private func summitPreview(_ arrange: (ProgramPreviewModel) -> Void) -> AppModel {
        let home = HomeModel(
            // e4a's Start asks for Overhead Press: its est. 1RM is left out.
            programs: .samples(
                maxes: self == .previewStartAsks
                    ? Program.sampleMaxes.filter { $0.key != "overhead-press" } : Program.sampleMaxes,
                today: .mockToday),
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
