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
    /// Every set logged, then the superset's members opened from their rows: Plyo Push-up, a plain member, and
    /// Copenhagen Plank, a timed one (the live demo's superset, open members' name rows).
    case liveSupersetMember = "live.supersetMember"
    case liveSupersetHold = "live.supersetHold"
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
    /// A new exercise from inside Add exercise (Ben's pick C, 2026-12-04; `docs/decisions/2026-12-04-new-exercise-in-
    /// picker/`): "Viking Press" searched for (the demo's "Landmine Press" is a built-in now) and nothing found, its
    /// one row (n-c-row); the form pushed inside the
    /// sheet with the name (n-a-form); kept, the list with it first, picked and tagged "New" (n-a-saved).
    case liveAddNoMatch = "live.add.noMatch"
    case liveAddNewExercise = "live.add.newExercise"
    case liveAddMade = "live.add.made"
    /// Swap on Barbell Row's card (`DesignedState+Swap.swift`): the sheet as it opens, its Add reason pill grey; Machine
    /// busy picked in the pill; Dumbbell Row swapped in, the card reading "for Barbell Row · Machine busy"; No equipment
    /// picked, Suggested reordered for it, bodyweight first.
    case liveSwap = "live.swap"
    case liveSwapReason = "live.swapReason"
    case liveSwapped = "live.swapped"
    case liveSwapSuggested = "live.swap.suggested"
    /// A workout without a program: empty (mock 2a), its picker (3), three exercises in (4a). `liveWithoutProgram()`.
    case liveWithoutProgramEmpty = "live.withoutProgram.empty"
    case liveWithoutProgramPicker = "live.withoutProgram.picker"
    case liveWithoutProgramExercises = "live.withoutProgram.exercises"
    /// That workout finished, read back (`withoutProgramRead()`): Workout complete, compared with the live demo's,
    /// its top card being mock 6's.
    case liveWithoutProgramComplete = "live.withoutProgram.complete"
    case sessionRead = "session.read"
    /// `session.read` with the Weight setting at kilograms (README "Units"): its mock is `session.read`'s, in pounds.
    case sessionReadKilograms = "session.readKilograms"
    case sessionEdit = "session.edit"
    /// `session.edit` with the Weight setting at kilograms: its mock is `session.edit`'s, in pounds.
    case sessionEditKilograms = "session.editKilograms"
    /// Mock 6: a workout without a program's Session detail.
    case sessionWithoutProgram = "session.withoutProgram"
    case historyList = "history.list"
    /// Mock 5: History with a group "Without a program" above Pillars.
    case historyWithoutProgram = "history.withoutProgram"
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
    /// Not a demo of its own: the day of a workout without a program picked, drawn beside the Done demo.
    case calendarWithoutProgram = "calendar.withoutProgram"
    case settingsGeneral = "settings.general"
    case settingsKilograms = "settings.kilograms"
    /// Not a demo of its own (Ben's pick 8, 2026-12-04): APEX holding no record, so Backup offers Bring over old
    /// records, drawn beside the Settings demo, which has no such row.
    case settingsEmpty = "settings.empty"
    /// No demo draws it: what Bring over old records brought over, pushed over Settings, drawn beside the Settings
    /// demo it is reached from.
    case settingsBringOverReport = "settings.bringOverReport"
    /// The Backup page (Ben's pick B2, "Make a copy now" as option 1), drawn beside the picture he picked from.
    case backupStatus = "backup.status"
    /// The Backup page after a restore (B4, option 1): Undo restore beside Make a copy now.
    case backupRestored = "backup.restored"
    /// One copy's page (B3): the phone against the copy, Restore this copy.
    case backupCopy = "backup.copy"
    /// Welcome back over the app on a fresh install (B5).
    case backupWelcome = "backup.welcome"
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
    case exerciseAddLinkFetched = "exercise.addLinkFetched"
    case exerciseResources = "exercise.resources"
    case exerciseKilograms = "exercise.kilograms"
    /// Not a demo of its own: Bench Press's Sessions page with a row "Without a program", drawn beside the
    /// Exercise detail demo.
    case exerciseWithoutProgram = "exercise.withoutProgram"
    case exercisesArchived = "exercises.archived"
    case runTab = "run.tab"
    case runDetail = "run.detail"
    case runLog = "run.log"
    case runLogPast = "run.logPast"
    case runEdit = "run.edit"
    case runRuns = "run.runs"
    case runTrends = "run.trends"

    /// The app as the state's mock shows it.
    @MainActor public func appModel() -> AppModel {
        switch self {
        case .homeWorkoutDay, .homePaused, .homeNoProgram, .homeCheckIn, .homeEvening, .homeProgramComplete,
            .homeScrolledLongName, .settingsGeneral, .settingsKilograms, .settingsEmpty, .settingsBringOverReport,
            .backupStatus, .backupRestored, .backupCopy, .backupWelcome:
            // Settings and Backup are pushed over Home; Welcome back covers it.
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
            .liveAllLogged, .liveSupersetMember, .liveSupersetHold,
            .liveTimed, .liveTimeEditor, .liveFailure, .liveComplete, .liveSkip, .sessionRead, .sessionReadKilograms,
            .sessionEdit, .liveKilograms, .liveCompleteKilograms, .liveSetEditorKilograms, .sessionEditKilograms,
            .liveEditSets, .liveAdd, .liveAddPicked, .liveAddFilter, .liveAddNoMatch, .liveAddNewExercise, .liveAddMade,
            .liveSwap, .liveSwapReason, .liveSwapped, .liveSwapSuggested, .liveWithoutProgramEmpty,
            .liveWithoutProgramPicker, .liveWithoutProgramExercises:
            return isWithoutProgram ? liveWithoutProgram() : liveWorkout()
        case .historyList, .historyFilter, .calendarToday, .calendarOtherMonth, .calendarDone, .calendarTwoSessions,
            .calendarMissed, .calendarUpcoming, .calendarRest, .calendarRunDay, .calendarRestRun, .calendarEndedRun,
            .historyWithoutProgram, .sessionWithoutProgram, .liveWithoutProgramComplete, .calendarWithoutProgram,
            .exerciseWithoutProgram:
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
            .exerciseAddLink, .exerciseAddLinkFetched, .exerciseResources, .exercisesArchived, .progressPastPrograms,
            .progressPastProgramsEmpty, .pastProgramsList:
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

    /// A Session detail state: the live demo's workout finished, then opened from History.
    private var isSession: Bool {
        [.sessionRead, .sessionReadKilograms, .sessionEdit, .sessionEditKilograms].contains(self)
    }

    /// The demo's Every set logged, with or without a superset's member opened after it.
    private var isAllLogged: Bool { [.liveAllLogged, .liveSupersetMember, .liveSupersetHold].contains(self) }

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
            try pickersLifts(in: store, before: started)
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
            guard self == .liveRPE || isPrompt || isAllLogged || isComplete else { return }
            try log("barbell-row", 1...4, SetValues(pounds: 165, reps: 8))
            // The demo's "Go to 170 lb?" prompt is Barbell Row rated 6: felt easy, under its cap of 8.
            try store.rate(exerciseID: "barbell-row", rpe: isPrompt ? 6 : 8)
            // The demo's Effort slider and Every set logged are drawn with no rest running.
            guard isAllLogged || isComplete else { return try store.skipRest() }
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
}

extension DesignedState {
    /// The screen the state belongs to: the part of its name before the dot.
    public var screen: String { String(rawValue.prefix { $0 != "." }) }

    /// What to say when a state is asked for by a name that is not one.
    public static func unknownMessage(for name: String) -> String {
        "Unknown state \(name). Known states: \(allCases.map(\.rawValue).joined(separator: ", "))"
    }

    /// A live or Session detail state drawn with the Weight setting at kg.
    var isKilograms: Bool {
        [.sessionReadKilograms, .liveKilograms, .liveCompleteKilograms, .liveSetEditorKilograms, .sessionEditKilograms]
            .contains(self)
    }
}
