import Core
import Foundation
import OSLog
import Observation
import Training

/// Programs' model (the Library): every built-in program as a card, the active one alone under "Active".
/// Design: APEX README, "Lists, search, filters" › Programs; overview-decisions, Library turns 1 to 4.
@Observable public final class ProgramsModel {
    /// The cards in their sections, or the failure of the read they come from.
    public private(set) var content: Loaded<[ProgramsSection]> = .failed(StorageFailure(reason: "Not read yet"))

    /// The card of the program the app is on, from the same read: nil when none is active. Home shows it.
    public var activeCard: Loaded<ProgramCard?> {
        content.map { sections in sections.flatMap(\.cards).first(where: \.isActive) }
    }

    /// The overview of the program the app is on, as the last read found it. Nil when none is active, and when
    /// that read failed. `browse` opens Programs from it; `changed` is called once a write to its run has gone
    /// through (it was paused, resumed or ended).
    public func overview(browse: @escaping () -> Void, changed: @escaping () -> Void) -> ProgramOverviewModel? {
        guard let active = activeProgress else { return nil }
        let overview = ProgramOverviewModel(
            program: active.program,
            run: active.run,
            workouts: active.workouts,
            storage: storage,
            today: today,
            browse: browse,
            changed: changed
        )
        // The programs as of each read, so an exercise edited since is named as edited.
        overview.content.readHistory = { [storage] in
            try Self.historyEntries(of: storage, programs: self.programs)
        }
        return overview
    }

    /// The run the app is on with its program, on the day of the last read: Home's cards are made from it, so
    /// they and the active program's card here are of one read and one day. Nil when none is active, and when
    /// that read failed.
    private(set) var activeProgress: RunProgress?
    /// The days a run was logged on, for the dots under This week's and the Workout strip's circles. Empty when the
    /// read failed, which is logged: the dots are context, as `runHistory`'s cards are, and Home is that read's
    /// failure through its check-in.
    private(set) var runDays: Set<Day> = []
    /// The days a finished workout counts for, of any run or none: done on both strips, as in Calendar
    /// (`HistoryStorage.finishedWorkoutDays`). Read with the run: a read that fails is Programs' failure.
    private(set) var workoutDays: Set<Day> = []
    /// What the strips mark on which day: `workoutDays` and `runDays`.
    var weekDays: WeekStripDay.Days { WeekStripDay.Days(workouts: workoutDays, runs: runDays) }
    /// A History run row's tap, for every History this model makes (Home's and the Workout tab's): the Run tab's
    /// detail sheet. `AppModel` sets it, as the tabs do not know each other.
    var showRun: (UUID, _ closed: @escaping () -> Void) -> Void = { _, _ in }
    /// "Replay the story" on any summary this model makes, Past programs' too: the review over the app, as a replay.
    /// `AppModel` sets it, as it shows the review.
    var replay: (ProgramSummaryModel) -> Void = { _ in }

    /// Home's "Resume program": resumes the run the app is on, on the day it is now. Nil when the write went
    /// through, and when no program is active. When it failed, the failure and what to call it. The caller reads
    /// again.
    func resume() -> (title: String, failure: StorageFailure)? {
        guard let program = activeProgress?.program else { return nil }
        let title = "Could not resume \(program.name)"
        return StorageFailure.writing(title, logger: logger) { try storage.resumeRun(on: today()) }
            .map { (title, $0) }
    }

    /// The est. 1RMs in pounds by exercise, or the failure of their read. The Workout tab plans a main lift's
    /// weight from one.
    func estimatedMaxes() -> Loaded<[Exercise.ID: Double]> {
        storage.readEstimatedMaxes(logger: logger)
    }

    /// The units the Workout tab shows its planned weights in (the standard ones when the read fails, logged).
    func measures() -> Measures {
        storage.readMeasures(logger: logger)
    }

    /// The preview of a program, for its card to open. Nil for the active program, which opens its overview, and
    /// for an id that is no program's. `started` is called once, when that program has been started.
    public func preview(of id: Program.ID, started: @escaping () -> Void) -> ProgramPreviewModel? {
        if case .loaded(let active?) = activeCard, active.id == id { return nil }
        guard let program = programs.first(where: { $0.id == id }) else { return nil }
        return ProgramPreviewModel(
            program: program, catalog: programs, storage: storage, today: today, started: started)
    }

    /// The run that ended last, from the same read, as it ran (its finished workouts with it), for Home to show
    /// while no program is active. Nil while one is, when no run has ever ended, when the read failed, and for a
    /// program this build does not have.
    private(set) var lastEnded: EndedProgram?

    /// The workout in progress, from the same read. Nil when none is, and when the read failed.
    private(set) var openWorkout: WorkoutRecord?
    /// The run's finished workouts with their numbers, newest first, of the run the app is on or the one that ended
    /// last; nil while a workout is open, with no run, or when a workout this build lacks stops the read
    /// (`readRunHistory()`).
    private(set) var runHistory: [HistoryEntry]?
    /// Why the read of `runHistory` failed, when it did: Home shows it in its place.
    private(set) var historyFailure: StorageFailure?

    /// The app's programs as written (`Program.builtIn`).
    private let definitions: [Program]
    /// The same programs with Ben's edits of their exercises laid over them (`ExerciseCatalog`), as of the last
    /// read: everything this model makes is handed these, so every screen names an exercise as he edited it.
    private var programs: [Program]
    /// Settings over the same storage.
    package func settings(version: String, notifications: any Notifications) -> SettingsModel {
        SettingsModel(storage: storage, notifications: notifications, version: version, zone: zone)
    }

    /// History over the same storage and the same programs (`HistoryModel`).
    package func history() -> HistoryModel {
        let history = HistoryModel(storage: storage, programs: self.programs)
        history.openRun = showRun
        return history
    }

    /// Calendar over History's storage and programs, shown the run this model read last at each of its reads. With
    /// no run its weeks open on the ended run's day, else on Sunday, the day all of Ben's programs open on.
    /// Its day cards' recovery is read from `recovery`.
    package func calendar(recovery: (any RecoverySource)? = nil) -> CalendarModel {
        // Programs holds no Calendar, so holding Programs here makes no cycle.
        CalendarModel(storage: storage, programs: programs, recovery: recovery) {
            let progress = self.activeProgress
            let opens = progress?.weekOpens ?? self.lastEnded?.progress.weekOpens ?? .sunday
            return CalendarModel.Source(today: self.today(), progress: progress, weekOpens: opens)
        }
    }

    /// All exercises over History's storage and programs (Progress's All exercises card).
    package func allExercises() -> AllExercisesModel {
        AllExercisesModel(storage: storage, programs: definitions, today: today)
    }

    /// Past programs over the same storage, on the same day, their summaries' Recovery cards from `recovery`.
    package func pastPrograms(recovery: (any RecoverySource)?) -> PastProgramsModel {
        let past = PastProgramsModel(storage: storage, programs: definitions, today: today, recovery: recovery)
        past.replays = { [weak self] in self?.replay($0) }
        return past
    }

    /// The Progress tab over History's storage and programs, shown the run this model read last at each of its
    /// reads; its weeks open as Calendar's do.
    package func progress() -> ProgressModel {
        let progress = ProgressModel(storage: storage) { self.progressSource() }
        progress.exerciseDetail = { self.exerciseDetail(of: $0) }
        progress.makeAllExercises = { self.allExercises() }
        return progress
    }

    /// The Run tab over the same storage, on the same day.
    package func runLog() -> RunModel {
        RunModel(storage: storage, today: today, programs: definitions) { self.progressSource() }
    }

    /// Exercise detail of `exercise`, over the read Progress makes (plan 2026-12-02-exercise-detail).
    package func exerciseDetail(of exercise: Exercise) -> ExerciseDetailModel {
        ExerciseDetailModel(exercise: exercise, storage: storage, programs: definitions) { self.progressSource() }
    }

    /// What Home's read knows that History's does not, at each read of Progress and of Exercise detail.
    private func progressSource() -> ProgressModel.Source {
        let active = activeProgress
        let ended = lastEnded?.progress
        let opens = active?.weekOpens ?? ended?.weekOpens ?? .sunday
        return ProgressModel.Source(
            today: today(), active: active, lastEnded: ended, weekOpens: opens, programs: programs)
    }

    /// Home's check-in over the same storage, on the same day.
    package func checkIn() -> CheckInModel {
        CheckInModel(storage: storage, today: today, now: now, zone: zone)
    }

    /// Session detail of the finished workout `id`, its That day read from `recovery`.
    func sessionDetail(_ id: UUID, recovery: (any RecoverySource)?) -> SessionDetailModel {
        SessionDetailModel(id: id, storage: storage, recovery: recovery, programs: self.programs)
    }

    private let storage: any AppStorage
    /// The day it is now. Home reads its Recovery card for it too.
    let today: () -> Day
    /// The moment it is now, and the time zone the phone is in: what a workout and a set are stored with. The app's
    /// one clock: a view that shows time since a stored moment reads it too, never the system's.
    package let now: () -> Date
    let zone: () -> TimeZone
    private let logger = Logger(subsystem: "com.cadre.apex", category: "ScreenModels")

    /// `today` is the day it is now; `now` the moment and `zone` where the phone is.
    public init(
        programs: [Program],
        storage: any AppStorage,
        today: @escaping () -> Day,
        now: @escaping () -> Date = { .now },
        zone: @escaping () -> TimeZone = { .autoupdatingCurrent }
    ) {
        definitions = programs
        self.programs = programs
        self.storage = storage
        self.today = today
        self.now = now
        self.zone = zone
        refresh()
    }

    /// Start Workout and Do this today: starts `session` of week `week` of the run, now, where the phone is
    /// (Ben, 2026-12-01, 9A). Nil when the write went through; when it failed, the failure. The caller reads again.
    func startWorkout(_ session: Program.Session, inWeek week: Int) -> StorageFailure? {
        StorageFailure.writing("Could not start \(session.name)", logger: logger) {
            try storage.startWorkout(week: week, sessionID: session.id, at: now(), in: zone())
        }
    }

    /// "Log a workout without a program", under No Active Program and the paused card: starts one now, where the
    /// phone is, whether a run is on or not, and touches no run (Ben, pick 6: it stands alone). Nil when the write
    /// went through; when it failed, the failure. The caller reads again.
    func startWorkoutWithoutProgram() -> StorageFailure? {
        StorageFailure.writing("Could not start the workout", logger: logger) {
            try storage.startWorkoutWithoutProgram(at: now(), in: zone())
        }
    }

    /// The workout in progress as a live workout's model, or nil when none is, or its session is not in the
    /// program this build has. A workout without a program is one whatever run is on or paused. `ended` is called
    /// when it is finished, with Workout complete, or discarded.
    func liveWorkout(
        maxes: [Exercise.ID: Double], ended: @escaping (WorkoutComplete?) -> Void
    ) -> LiveWorkoutModel? {
        guard let record = openWorkout else { return nil }
        let program: Program?
        let session: Program.Session
        if let place = record.place {
            guard let ofRun = activeProgress?.program,
                let planned = ofRun.sessions.first(where: { $0.id == place.sessionID })
            else { return nil }
            (program, session) = (ofRun, planned)
        } else {
            (program, session) = (nil, .withoutProgram)
        }
        return LiveWorkoutModel(
            program: program,
            session: session,
            record: record,
            storage: storage,
            maxes: maxes,
            now: now,
            zone: zone,
            ended: ended
        )
    }

    /// Reads the run and the day again. The screen calls it each time it appears: the day changes under an app
    /// left open, and the run changes when a program is started. A read that fails takes the programs off the
    /// screen and puts the failure there: it must never look like no program.
    public func refresh() {
        activeProgress = nil
        lastEnded = nil
        openWorkout = nil
        runHistory = nil
        historyFailure = nil
        runDays = []
        workoutDays = []
        do {
            programs = try ExerciseCatalog(programs: definitions, stored: storage.exercises()).programs
            let run = try storage.currentRun()
            // What ended is said only while no program is active, so it is read only then.
            let ended = run == nil ? try storage.lastEndedRun() : nil
            let workouts = run == nil ? [] : try storage.finishedWorkouts()
            // A workout without a program is open with no run as well as with one.
            openWorkout = try storage.openWorkout()
            workoutDays = try storage.finishedWorkoutDays()
            content = makeContent(run: run, workouts: workouts)
            lastEnded = ended.flatMap { EndedProgram($0, of: programs, on: today()) }
        } catch {
            // Nothing of a read that failed is left to act on: the run, the open workout, what ended.
            activeProgress = nil
            openWorkout = nil
            lastEnded = nil
            content = .failed(StorageFailure(reason: String(describing: error)))
        }
        if case .failed(let failure) = content {
            logger.error("Programs could not be read: \(failure.reason, privacy: .public)")
            return
        }
        // Read with every read of Programs (so every screen's refresh pays for it), but only Home's cards show
        // it: one that fails is Home's failure (`HomeModel.program`), never Programs' or the overview's.
        do {
            runHistory = try readRunHistory()
        } catch {
            historyFailure = StorageFailure(reason: String(describing: error))
            logger.error("The run's history could not be read: \(String(describing: error), privacy: .public)")
        }
        do {
            runDays = Set(try storage.loggedRuns().map(\.day))
        } catch {
            logger.error("The runs could not be read: \(String(describing: error), privacy: .public)")
        }
    }

    /// The run's finished workouts as History knows them (`HistoryEntry`: their numbers, PRs judged against every
    /// workout before each), newest first: of the run the app is on, else of the one that ended last. Read on every
    /// refresh, for Home's evening card, its celebration card and the Program
    /// card's PRs (home-decisions 24a's stat row), each a count History alone can judge (stated debt: History reads
    /// every workout there is, fine at hundreds; cache it per run if it ever shows). Not while a workout is open with a run on, when Resume holds Today's place: every set's write would read it all
    /// again. A workout of a program or session this build lacks, in any run, costs the cards and is logged, never
    /// Home: they are context, as the ended run's line is (`EndedProgram.init`).
    private func readRunHistory() throws -> [HistoryEntry]? {
        // With no run on, an open workout is one without a program: the ended run's card stays under it, its PRs read.
        guard openWorkout == nil || activeProgress == nil, let progress = activeProgress ?? lastEnded?.progress else {
            return nil
        }
        let ids = Set(progress.workouts.compactMap(\.id))
        do {
            return try Self.historyEntries(of: storage, programs: programs)
                .filter { $0.record.id.map(ids.contains) ?? false }
        } catch let lacking as HistoryEntry.NotInThisBuild {
            logger.error("The run's finished workouts have no cards: \(lacking.description, privacy: .public)")
            return nil
        }
    }

    /// Every finished workout there is, as History knows them: each one's PRs judged against every workout before it.
    private static func historyEntries(of storage: any AppStorage, programs: [Program]) throws -> [HistoryEntry] {
        try HistoryEntry.entries(of: storage.history(), programs: programs)
    }

    private func makeContent(run: ProgramRun?, workouts: [WorkoutRecord]) -> Loaded<[ProgramsSection]> {
        let today = today()
        guard let run else {
            let cards = programs.map { ProgramCard($0, today: today) }
            return .loaded([ProgramsSection(label: nil, cards: cards, cardsBefore: 0)])
        }
        guard let active = programs.first(where: { $0.id == run.programID }) else {
            // Not "no program": Ben is on one, and this build cannot say which.
            return .failed(
                StorageFailure(reason: "The current run is of a program this build does not have: \(run.programID)"))
        }
        activeProgress = RunProgress(run: run, of: active, on: today, workouts: workouts)
        let others = programs.filter { $0.id != active.id }.map { ProgramCard($0, today: today) }
        let activeSection = ProgramsSection(
            label: "Active", cards: [ProgramCard(active, run: run, today: today)], cardsBefore: 0)
        guard !others.isEmpty else { return .loaded([activeSection]) }
        return .loaded([
            activeSection,
            ProgramsSection(label: "All programs", cards: others, cardsBefore: activeSection.cards.count),
        ])
    }
}

// A run's Program summary and its story: Home's, End program's, Workout complete's and Replay the story's.
extension ProgramsModel {
    /// The Program summary of the run the app is on once it is past its last week (Home's program-complete card),
    /// else of the run that ended last (Home's ended card, and End program). Nil mid-program (NEEDS BEN 1), and with
    /// no run to report. Its Recovery card is read from `recovery`.
    func summary(recovery: (any RecoverySource)?) -> ProgramSummaryModel? {
        if let active = activeProgress {
            guard active.isFinished else { return nil }
            return summary(of: active, endedOn: nil, recovery: recovery)
        }
        return lastEnded.map { summary(of: $0.progress, endedOn: $0.endedOn, recovery: recovery) }
    }

    /// The summary of the run `progress`, ended on `endedOn`, its "Replay the story" answered by `replay`.
    private func summary(
        of progress: RunProgress, endedOn: Day?, recovery: (any RecoverySource)?
    ) -> ProgramSummaryModel {
        let summary = ProgramSummaryModel(
            progress: progress, endedOn: endedOn, storage: storage, programs: programs, recovery: recovery)
        summary.replays = { [weak self] in self?.replay($0) }
        return summary
    }

    /// The story of `summary`'s run told again from its summary (its "Replay the story"): no View program summary,
    /// and ✕ goes back to the summary.
    package func review(replaying summary: ProgramSummaryModel) -> ProgramReviewModel {
        ProgramReviewModel(summary: summary, of: summary.program, units: units(), opened: .replay)
    }

    /// The Program review of the run the app is on, when finished workout `id` did its last session
    /// (`RunProgress.didLastSession`): Workout complete's Done opens it (3c). Its Program summary, which View
    /// program summary opens, is the same run's, read mid-run (the summary's own way in waits for the run's last
    /// week to end), its Recovery card read from `recovery`. Nil for any other workout, and with no run.
    package func review(after id: UUID, recovery: (any RecoverySource)?) -> ProgramReviewModel? {
        guard let active = activeProgress, active.didLastSession(id) else { return nil }
        return ProgramReviewModel(
            summary: summary(of: active, endedOn: nil, recovery: recovery),
            of: active.program,
            units: units(),
            opened: .finished
        )
    }

    /// The Weight setting, for a review's weights.
    private func units() -> Loaded<Units> { .reading("The units", logger: logger) { try storage.units() } }
}
