import Core
import Foundation
import Observation
import Training

/// The Workout tab at rest: this week of the run the app is on, the day picked on its strip, and that day's
/// session laid out. It shows the run Programs' one read found, as Home does, so the two tabs never disagree.
/// Design: workout-decisions, "Workout tab at rest: where it stands"; workout-notes, "The Workout tab at rest".
@Observable public final class WorkoutModel {
    /// The day picked on the strip, with the day it was picked on and the run it was picked in. A pick lasts the
    /// day it was made, and the tab opens on today again the next (workout-notes: "The tab opens on today"); it
    /// is of that run, and a program started the same day opens on today too.
    private var pick: Pick?
    /// The est. 1RMs, or the failure of their read: a main lift's row plans its weight from one.
    private var maxes: Loaded<[Exercise.ID: Double]>
    /// The units that weight is shown in, read with the est. 1RMs.
    private var measures: Measures
    private let programs: ProgramsModel
    /// The workout in progress: while it runs the tab is the workout (workout-notes, "The live workout"). Kept
    /// across reads, so the part and the card open stay where he left them.
    public private(set) var live: LiveWorkoutModel?
    /// Workout complete, from Finish until Done: the tab shows it in the workout's place (APEX README, "Workout
    /// complete"). Held here, never stored, so a kill leaves it.
    public private(set) var complete: WorkoutComplete?
    /// History, pushed from the tab's bar button (Ben, 2026-12-01: "top right of the workout home page should have
    /// it too since there is nothing up there right now"). Nil while it is not shown.
    public var history: HistoryModel? {
        for case .history(let history) in path { return history }
        return nil
    }
    /// A start that failed: the alert says it, under `failureTitle`.
    public var failure: StorageFailure?
    public private(set) var failureTitle = "Could not start the workout"

    /// Opens Programs. The app sets it: Programs is pushed over Home, and this tab does not know the others.
    var choosePrograms: () -> Void = {}
    /// Resumes the run, as Home's paused card does. The app sets it.
    var resume: () -> Void = {}
    /// Reads the app's data again. The app sets it: the read is one for every tab.
    var readAgain: () -> Void = {}
    /// Set by the app: Done on Workout complete of workout `id`, after the tab is back on today. The app opens the
    /// Program review when it did the run's last session (3c).
    var finished: (UUID) -> Void = { _ in }
    /// Set by the app: a workout was just finished, and Workout complete is showing. The backup copies then.
    var completed: () -> Void = {}
    /// Makes a workout's Session detail. The app sets it: Home holds where That day reads from.
    var sessionDetail: ((UUID) -> SessionDetailModel)?
    /// What is pushed over the tab: History, and Session detail (`WorkoutDestination`).
    public var path: [WorkoutDestination] = []
    /// The lock-screen card and the rest-over banner: told after every read.
    private let presence: any WorkoutPresence

    public init(programs: ProgramsModel, presence: any WorkoutPresence = NoPresence()) {
        self.programs = programs
        self.presence = presence
        maxes = programs.estimatedMaxes()
        measures = programs.measures()
        follow()
    }

    /// What the tab shows, or the failure of the read it comes from. Never "no program" without a read that found
    /// none, and never a week whose main lifts have lost their weights to a read that failed. The cards that show
    /// no day read no est. 1RM, so a failed read of those takes none of them away.
    public var content: Loaded<WorkoutContent> {
        switch programs.activeCard {
        case .failed(let failure):
            return .failed(failure)
        case .loaded(let card):
            guard card != nil, let progress = programs.activeProgress else {
                return .loaded(
                    WorkoutContent(
                        subheader: nil, body: .card(.noProgram(eyebrow: programs.lastEnded?.line), .choosePrograms)))
            }
            let planned = progress.planned
            // Which card, and that paused comes before finished, is Today's own rule on Home.
            switch TodayCard(progress, planned: planned) {
            case .paused(let card):
                return .loaded(WorkoutContent(subheader: progress.subheader, body: .card(card, .resume)))
            case .upNext(let card):
                return .loaded(WorkoutContent(subheader: progress.subheader, body: .card(card, .choosePrograms)))
            // Built with no open workout, Today is never Resume here: while one runs the tab is the live workout.
            // Nor evening, built with no finished workouts: the tab shows the day done on its own card.
            case .workout, .rest, .resume, .evening:
                return maxes.map { maxes in
                    let week = WorkoutWeek(
                        progress,
                        planned: planned,
                        picked: pickedDay(in: progress),
                        maxes: maxes,
                        measures: measures,
                        days: programs.weekDays,
                        runs: programs.loggedRuns)
                    return WorkoutContent(subheader: progress.subheader, body: .week(week))
                }
            }
        }
    }

    /// A day of the strip: shows it. Rest days included (workout-decisions turn 3: "every day tappable").
    public func pick(_ day: Day) {
        guard let progress = programs.activeProgress else { return }
        pick = Pick(day: day, madeOn: progress.today, run: progress.run)
    }

    /// Puts the tab on today. Home's Preview session lands here (home-decisions 4c), and its Start Workout lands
    /// here and then starts today's session (Ben, 2026-12-03), past a
    /// Workout complete still showing, as Done would, and past History or a Session detail left open on the tab.
    public func showToday() {
        pick = nil
        complete = nil
        path = []
    }

    /// The button of the tab's one card, when it shows a card and no day.
    public func act(_ action: WorkoutAction) {
        switch action {
        case .choosePrograms: choosePrograms()
        case .resume: resume()
        }
    }

    /// Start Workout and Do this today: the session of the day shown starts now, today, and moves nothing
    /// (workout-decisions, Locked 2026-11-21). The tab is then the workout.
    public func start() {
        guard let progress = programs.activeProgress else { return }
        let day = pickedDay(in: progress) ?? progress.today
        // The day's first session not done: a day may plan two (workout-notes: "Nothing ... may assume one").
        guard
            let planned = progress.planned[day]?.first(where: {
                progress.workout(doing: $0.session, inWeek: $0.week) == nil
            })
        else { return }
        failureTitle = "Could not start the workout"
        failure = programs.startWorkout(planned.session, inWeek: planned.week)
        readAgain()
    }

    /// The card's "Log a workout without a program", with no program running, or the run paused or
    /// finished: a workout without one starts now, and the tab is then the workout, empty
    /// (plan 2026-12-04-workout-without-a-program).
    public func logWithoutProgram() {
        failureTitle = "Could not start the workout"
        failure = programs.startWorkoutWithoutProgram()
        readAgain()
    }

    /// The done card's View session: the workout's Session detail.
    public func viewShownSession() {
        guard case .loaded(let content) = content, case .week(let week) = content.body, let id = week.doneWorkout
        else { return }
        openSession(id)
    }

    /// A row of Logged today: a session's opens its Session detail (workout-decisions, the Workout demo's note); a
    /// run's opens the run's detail sheet over the tab, as a run's own row in History does (`ProgramsModel.showRun`).
    public func open(_ row: LoggedRow) {
        switch row.opens {
        case .session(let id): openSession(id)
        case .run(let id): programs.showRun(id) {}
        }
    }

    /// Workout complete's View session: the workout just finished.
    public func viewCompletedSession() {
        if let id = complete?.workoutID { openSession(id) }
    }

    /// Pushes Session detail. Deleted there, it leaves the path, and the tab comes back on today when it was
    /// Workout complete's workout (Delete then has nothing left to show there).
    private func openSession(_ id: UUID, at exercise: Exercise.ID? = nil) {
        guard let detail = sessionDetail?(id) else { return }
        detail.focus = exercise
        // Already gone (deleted from History while Workout complete showed it): nothing to push, and nothing left
        // for Workout complete to show.
        guard detail.page != .loaded(nil) else {
            if complete?.workoutID == id { showToday() }
            return
        }
        detail.leave = { [weak self, weak detail] in
            guard let self else { return }
            path.removeAll { if case .sessionDetail(let shown) = $0 { shown === detail } else { false } }
            if complete?.workoutID == id { showToday() }
        }
        detail.showExercise = { [weak self] in self?.openExercise($0) }
        path.append(.sessionDetail(detail))
    }

    /// A live card's Detail: the exercise's Exercise detail, on the tab's path, its rows opening Session detail
    /// and its Show all rows its own pages.
    private func openExercise(_ exercise: Exercise) {
        programs.exerciseDetail(of: exercise).push(
            onto: { [weak self] in self?.path.append(.exercise($0, $1)) },
            openingSessions: { [weak self] in self?.openSession($0, at: $1) })
    }

    /// Done on Workout complete: saves nothing (the workout was saved at Finish) and returns to the tab on today,
    /// which shows it done; the app then opens the Program review over it when the workout was the run's last
    /// session (3c).
    public func done() {
        let workout = complete?.workoutID
        showToday()
        if let workout { finished(workout) }
    }

    /// The tab appeared: the app reads again, the day and the run with it.
    public func appeared() {
        readAgain()
    }

    /// Reads the est. 1RMs and the units again, and follows the workout in progress. The app calls it after the
    /// read of the run.
    func refresh() {
        maxes = programs.estimatedMaxes()
        measures = programs.measures()
        history?.storageChanged()
        follow()
        for case .sessionDetail(let detail) in path { detail.storageChanged() }
        for case .exercise(let detail, nil) in path { detail.storageChanged() }
    }

    /// The bar button: pushes History, read as Home's is (`ProgramsModel.history()`).
    public func openHistory() {
        let history = programs.history()
        history.openSession = { [weak self] in self?.openSession($0) }
        path = [.history(history)]
    }

    /// The lock-screen card's Log set (layout "5+"): the live workout's rule (`LiveWorkoutModel.logFromCard`), then
    /// a wait until the card and the rest-over banner have the glance after it. The system may have launched the
    /// app in the background for the tap and suspends it once the tap returns, so the card must move before then.
    public func logFromCard(_ exerciseID: Exercise.ID, set number: Int, button: String) async {
        live?.logFromCard(exerciseID, set: number, button: button)
        await presence.settled()
    }

    /// The live workout as the last read found it: the same model, shown what was read, while it is the same
    /// workout; a new one when another started; none when it finished or was discarded. Every write reaches here
    /// through the bell, so the lock-screen card and the rest-over banner are told here, and only here.
    private func follow() {
        defer {
            if let live { presence.show(live.glance) } else { presence.end() }
        }
        guard let record = programs.openWorkout, case .loaded(let maxes) = maxes else {
            live = nil
            return
        }
        if let live, live.record.startedAt == record.startedAt, live.record.place == record.place {
            live.show(record, of: programs.activeProgress?.program, catalog: programs.catalog)
        } else {
            live = programs.liveWorkout(maxes: maxes) { [weak self] complete in
                self?.complete = complete
                self?.readAgain()
                // Nil is a discard: nothing was finished.
                if complete != nil { self?.completed() }
            }
            live?.openDetail = { [weak self] in self?.openExercise($0) }
        }
    }

    private func pickedDay(in progress: RunProgress) -> Day? {
        guard let pick, pick.madeOn == progress.today, pick.run.isSameRun(as: progress.run) else { return nil }
        return pick.day
    }

    /// A day picked on the strip.
    private struct Pick {
        let day: Day
        let madeOn: Day
        let run: ProgramRun
    }
}
