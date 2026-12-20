import Foundation
import OSLog
import Observation
import Training

/// Home's model, and the owner of the screens pushed over Home.
@Observable public final class HomeModel {
    /// The screens pushed over Home, the last one on top.
    public var path: [HomeDestination]
    /// Programs, pushed from Home. It makes the one read of the run the app is on, and Home shows its program from
    /// that read: the two screens can never disagree.
    public let programs: ProgramsModel
    /// The next-day pain check-in, above Today in every state of Home: it is of no program.
    public let checkIn: CheckInModel

    /// A Resume that could not be written. It is said on the screen: a write that fails never looks done.
    public var failure: StorageFailure?
    /// What the write that failed was: "Could not resume Pillars".
    public private(set) var failureTitle = ""
    /// The app's version and build, "0.1.0 (1)", which Settings shows. The app sets it from its bundle.
    public var version = ""
    /// The system's notifications (`Notifications`): the permission Settings asks, and the check-in's reminder
    /// Home schedules after every read. The app sets the system's; a designed state its own.
    public var notifications: any Notifications = NoNotifications() {
        didSet {
            reminders = NoticeQueue(.painCheckIn, notifications: notifications)
            remind()
        }
    }
    /// The wearable's account (WHOOP, segment 16): Settings' row, and what every read of Home brings up to date. The
    /// app sets it, with the recovery source that reads it (`RecoverySources.app(isDebugBuild:account:)`).
    public var recoveryAccount: (any RecoveryAccount)? {
        didSet {
            readRecovery()
            updateRecovery()
        }
    }
    /// The backup (issue 224): Settings' Backup row and the pages behind it. The app sets it, from `AppModel.backups`;
    /// a designed state sets a stand-in. Nil under a UI test, where the row is left out.
    public var backups: (any BackupLibrary)?
    /// The update of the account's readings under way, the last asked.
    @ObservationIgnored private var updating: Task<Void, Never>?
    /// Shows the Workout tab, on today. The app sets it: Home does not know the tabs.
    var showWorkout: () -> Void = {}
    /// Starts today's session as the Workout tab's Start Workout does, and shows the tab, now the live workout. The
    /// app sets it.
    var startWorkout: () -> Void = {}
    /// Starts a workout without a program as the Workout tab's line does, and shows the tab, now the live workout.
    /// The app sets it.
    var startWithoutProgram: () -> Void = {}

    /// The Recovery card, read from the recovery source on the day of the last read. While the account is connected
    /// and there is no number for today (nothing saved yet, or a read that failed), the waiting card, so the card
    /// never pops in (Ben, 2026-12-10). Otherwise nil with no source, when the source cannot be read, and when it has
    /// no number for today: no number is made up.
    public private(set) var recovery: RecoveryCard?
    private let recoverySource: (any RecoverySource)?
    /// The check-in's reminder on its way to the system: in order, once (`PlugQueue`).
    @ObservationIgnored private var reminders = NoticeQueue(.painCheckIn, notifications: NoNotifications())
    private let logger = Logger(subsystem: "com.cadre.apex", category: "ScreenModels")

    /// `recovery` is where the Recovery card reads from, through its gateway; nil for none, which gives no card.
    /// The app passes its one switch (`RecoverySources.app(isDebugBuild:)`), so a new place that makes Home
    /// passes it too or has no card.
    public init(programs: ProgramsModel, path: [HomeDestination] = [], recovery: (any RecoverySource)? = nil) {
        self.programs = programs
        self.path = path
        checkIn = programs.checkIn()
        recoverySource = recovery
        readRecovery()
    }

    /// Asks for the check-in's reminder as the last read found it: every save, answer, edit, delete and switch
    /// rings the bell and comes through `refresh`, so it never outlives what it is about.
    private func remind() {
        reminders.ask(checkIn.reminder)
    }

    // periphery:ignore - awaited by the Mac tests, which check what reached the gateway
    /// Waits for the reminder asked last.
    public func reminded() async { await reminders.settled() }

    /// The program the app is on as Home's cards show its run, or that none is active, or the failure of the read
    /// that would say which. Never "no program" without a read that found none.
    /// A check-in whose read failed is Home's failure too: the read is of the same database, and what is due is
    /// never passed off as nothing.
    public var program: Loaded<HomeProgram> {
        if case .failed(let failure) = checkIn.card { return .failed(failure) }
        // The PRs of the Program card, the evening card and the celebration card are History's: a read of it that
        // failed is never passed off as none.
        if let failure = programs.historyFailure { return .failed(failure) }
        return programs.activeCard.map { card in
            guard card != nil, let progress = programs.activeProgress else {
                // The run that ended last, as it ran. None when no program has ever ended.
                return programs.lastEnded.map {
                    .ended(HomeEndedRun($0, history: programs.runHistory, days: programs.weekDays))
                } ?? .none
            }
            return .active(
                HomeRun(
                    progress: progress,
                    open: programs.openWorkout,
                    finished: programs.runHistory,
                    days: programs.weekDays))
        }
    }

    /// Which card is at the top of Home: the screen fades it in when this changes.
    public var topCard: HomeTopCard {
        switch program {
        case .loaded(.active(let home)):
            switch home.today {
            case .workout, .rest: .program(home.programID)
            case .evening: .evening(home.programID)
            case .resume: .resume(home.programID)
            case .paused: .paused(home.programID)
            case .upNext: .upNext(home.programID)
            }
        case .loaded(.none), .loaded(.ended): resumeWithoutProgram == nil ? .noProgram : .resumeWithoutProgram
        case .failed: .failed
        }
    }

    /// The button of the card in Today's place. Start Workout starts today's session, as the Workout tab's does
    /// (Ben, 2026-12-03, on the phone: "if you press start workout, it should just start the workout"; the demo
    /// opened the tab, home-decisions 4c); Preview session is what opens the tab. Resume Workout opens it too, where
    /// the workout runs. The evening card is its own button: it opens the workout's Session
    /// detail (Home Explorations 13c, 20e). A rest day has no button.
    public func primary(of today: TodayCard) {
        switch today {
        case .workout: startWorkout()
        case .resume: resumeWorkout()
        case .evening(let card): openSession(card.workoutID)
        case .paused: resume()
        case .upNext: openPrograms()
        case .rest: break
        }
    }

    /// The text action under that button. Under Start Workout it is Preview session; under Resume program and
    /// Choose next program it is "Log a workout without a program": one starts, and the run stays as it is, paused or
    /// finished (Ben, pick 6: it stands alone).
    public func secondary(of today: TodayCard) {
        switch today {
        case .workout: showWorkout()
        case .paused, .upNext: startWithoutProgram()
        case .rest, .resume, .evening: break
        }
    }

    /// No Active Program's "Log a workout without a program": one starts, on the Workout tab.
    public func logWithoutProgram() { startWithoutProgram() }

    /// Resume Workout on a card of Home: the Workout tab, where the workout runs.
    public func resumeWorkout() { showWorkout() }

    /// With no program running, a workout without one that is open: Resume in No Active Program's place. Nil
    /// otherwise: with a run, Resume is Today (`TodayCard`).
    public var resumeWithoutProgram: ResumeCard? {
        guard programs.activeProgress == nil, let open = programs.openWorkout, open.place == nil else { return nil }
        return .withoutProgram(open)
    }

    /// The paused card's "Resume program", on Home and on the Workout tab: the run is resumed on the day it is
    /// now, and Home reads again. It asks nothing first, as the overview's does not. A write that fails is held
    /// for the app to say, whichever tab he is on, and nothing else changes. With no program active nothing is
    /// written.
    func resume() {
        if let failed = programs.resume() {
            failureTitle = failed.title
            failure = failed.failure
        } else {
            refresh()
        }
    }

    /// Reads again, and shows an open overview the run as the read found it, on the day it is now. The screen
    /// calls it each time it appears, the app when it comes back from the background (the day changes under an
    /// app left open), and an overview once it has paused, resumed or ended its run.
    public func refresh() {
        programs.refresh()
        checkIn.refresh()
        remind()
        readRecovery()
        updateRecovery()
        for case .history(let history) in path {
            history.storageChanged()
        }
        for case .settings(let settings) in path {
            settings.storageChanged()
        }
        for case .calendar(let calendar) in path {
            calendar.storageChanged()
        }
        for case .pastPrograms(let past) in path {
            past.storageChanged()
        }
        for case .sessionDetail(let detail) in path {
            detail.storageChanged()
        }
        for case .exercise(let detail, nil) in path {
            detail.storageChanged()
        }
        for case .overview(let overview) in path {
            guard let active = programs.activeProgress, active.run.isSameRun(as: overview.run) else {
                // An overview is of the run the app is on. When the read no longer finds that run (it failed, or
                // the app is on another) the overview goes, and Home says what the read found: left on top it
                // would go on showing what could no longer be read. Ended (End program), its summary stands in
                // its place, so Back goes to Home (summaryEnded's note).
                let ended = programs.lastEnded.map { $0.progress.run.isSameRun(as: overview.run) } ?? false
                path = ended ? summary().map { [.summary($0)] } ?? [] : []
                return
            }
            overview.show(active.run, workouts: active.workouts)
        }
    }

    /// Reads the Recovery card for today. A source that cannot be read is logged and the card left out, or waiting
    /// while the account is connected: Home's other cards are not taken away for it, since Recovery is context from
    /// outside the app.
    private func readRecovery() {
        guard let recoverySource else {
            recovery = nil
            return
        }
        let today = programs.today()
        let read: RecoveryCard?
        do {
            read = try recoverySource.recovery(on: today, days: RecoveryCard.days).flatMap { report in
                RecoveryCard(report, source: recoverySource.name, today: today)
            }
        } catch {
            let name = recoverySource.name
            logger.error("Recovery could not be read from \(name, privacy: .public): \(error, privacy: .public)")
            read = nil
        }
        let isConnected = recoveryAccount?.status() == .connected
        recovery = read ?? (isConnected ? .waiting(source: recoverySource.name, today: today) : nil)
    }

    /// Brings the account's readings up to date, off the screen's way (the account asks nothing when it did so
    /// lately), and reads the card again when they changed: at launch, at every read and after Connect.
    func updateRecovery() {
        guard let recoveryAccount else { return }
        updating = Task { [weak self] in
            guard await recoveryAccount.update() else { return }
            self?.recoveryChanged()
        }
    }

    // periphery:ignore - awaited by the Mac tests, which check what an update changed
    /// Waits for the update asked last.
    public func recoveryUpdated() async { await updating?.value }

    /// The account was connected, signed out or disconnected, or its readings changed: the card and Settings' row
    /// read again.
    func recoveryChanged() {
        readRecovery()
        for case .settings(let settings) in path {
            settings.readAccount()
        }
    }

    /// This week's card: opens Calendar (calendar-decisions, "Inherited from Home"), whose History button opens
    /// History over it, and whose day cards open a workout's Session detail or a session's preview.
    public func openCalendar() {
        let calendar = programs.calendar(recovery: recoverySource)
        calendar.showHistory = { [weak self] in self?.openHistory() }
        calendar.showWorkout = { [weak self] in self?.openSession($0) }
        calendar.showSession = { [weak self] in self?.show($0) }
        path.append(.calendar(calendar))
    }

    /// Programs' history button: Past programs over Home, a card's summary pushed after it.
    public func openPastPrograms() {
        let past = pastPrograms()
        past.opens = { [weak self] summary in
            summary.showExercise = { self?.openExercise($0) }
            self?.path.append(.summary(summary))
        }
        path.append(.pastPrograms(past))
    }

    /// Past programs, their summaries' Recovery cards read from Home's source: Progress's card makes its own here.
    func pastPrograms() -> PastProgramsModel {
        programs.pastPrograms(recovery: recoverySource)
    }

    /// History, from Calendar's History button.
    public func openHistory() {
        let history = programs.history()
        history.openSession = { [weak self] in self?.openSession($0) }
        path.append(.history(history))
    }

    /// A History row, a done session's row in the overview, or Calendar's done card: the workout's Session detail,
    /// which leaves the path once it is deleted or found gone. A workout already gone pushes nothing.
    func openSession(_ id: UUID, at exercise: Exercise.ID? = nil) {
        let detail = sessionDetail(id)
        guard detail.page != .loaded(nil) else { return }
        detail.focus = exercise
        detail.leave = { [weak self, weak detail] in
            self?.path.removeAll { if case .sessionDetail(let shown) = $0 { shown === detail } else { false } }
        }
        detail.showExercise = { [weak self] in self?.openExercise($0) }
        path.append(.sessionDetail(detail))
    }

    /// A lift's Exercise detail on Home's path, from Session detail or Program summary: its rows open Session
    /// detail here, and its Show all rows its own pages.
    private func openExercise(_ exercise: Exercise) {
        programs.exerciseDetail(of: exercise).push(
            onto: { [weak self] in self?.path.append(.exercise($0, $1)) },
            openingSessions: { [weak self] in self?.openSession($0, at: $1) })
    }

    /// The run's Program summary, its rows opening Exercise detail on Home's path.
    private func summary() -> ProgramSummaryModel? {
        let summary = programs.summary(recovery: recoverySource)
        summary?.showExercise = { [weak self] in self?.openExercise($0) }
        return summary
    }

    /// Session detail of the finished workout `id`, with That day read from Home's recovery source. The Workout
    /// tab's are made here too.
    func sessionDetail(_ id: UUID) -> SessionDetailModel {
        programs.sessionDetail(id, recovery: recoverySource)
    }

    /// Home's program-complete card and its ended program's card: the run's Program summary. Mid-program nothing
    /// opens (NEEDS BEN 1).
    public func openSummary() {
        if let summary = summary() { path.append(.summary(summary)) }
    }

    /// The Program review after finished workout `id`, when it did the run's last session; its Program summary's
    /// Recovery card from Home's source. Nil otherwise.
    func review(after id: UUID) -> ProgramReviewModel? {
        programs.review(after: id, recovery: recoverySource)
    }

    /// "Choose a program", and Up next's "Choose next program": opens Programs.
    public func openPrograms() {
        path = [.programs]
    }

    /// The active program's card on Home: opens its overview. With one already on the path it goes back to that
    /// one, so the active program's card in Programs, reached through the overview's menu, never stacks a second.
    /// With no program active it opens nothing.
    public func openOverview() {
        if let open = path.firstIndex(where: \.isOverview) {
            path = Array(path[...open])
            return
        }
        // A write to the run is followed by a read. Paused or resumed, the overview is shown what was read. Ended,
        // the run is no longer the app's: the read puts its summary in the overview's place (`refresh()`).
        let overview = programs.overview(
            browse: { [weak self] in self?.path.append(.programs) }, changed: { [weak self] in self?.refresh() })
        guard let overview else { return }
        overview.content.showSession = { [weak self] in self?.show($0) }
        overview.content.showWorkout = { [weak self] in self?.openSession($0) }
        path.append(.overview(overview))
    }

    /// A program's card in Programs: the active program's opens its overview, another's its preview. An id that is
    /// no program's opens nothing.
    public func open(program id: Program.ID) {
        if let preview = programs.preview(of: id, started: { [weak self] in self?.programStarted() }) {
            preview.content.showSession = { [weak self] in self?.show($0) }
            path.append(.preview(preview))
        } else if case .loaded(let active?) = programs.activeCard, active.id == id {
            openOverview()
        }
    }

    /// A session's row, in the overview or a program's preview, or Calendar's planned card: pushes the session's
    /// preview over that screen.
    private func show(_ preview: SessionPreview) {
        path.append(.session(preview))
    }

    /// Start went through: back to Home, which now shows the program.
    private func programStarted() {
        path = []
        refresh()
    }
}
