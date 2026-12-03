import Core
import OSLog
import Observation
import Training

/// The overview of the program the app is on: where its run stands, its weeks and its progression, and the
/// menu: Change schedule, Pause program or Resume program, End program, and the way to Programs. Design: APEX
/// README, "Lists, search, filters" › Program overview and Program actions; overview-decisions, turns 1 to 22.
@Observable public final class ProgramOverviewModel {
    /// The program's name.
    public let title: String
    /// Weeks and Progression, and the sheet a row opens.
    public let content: ProgramContentModel

    /// The top card.
    public var card: OverviewCard { OverviewCard(progress) }
    /// The card above it while the run is paused. Nil when it is not.
    public var pausedCard: PausedCard? { PausedCard(progress) }
    /// Whether the run is paused: the menu then reads Resume program where it read Pause program.
    public var isPaused: Bool { progress.pausedSince != nil }

    /// Whether the menu offers Change schedule: only while a week follows the one the run is in, since a choice
    /// starts next week.
    public var canChangeSchedule: Bool { progress.hasWeekAhead }
    /// Change schedule's sheet. Nil while it is closed.
    public var schedule: ChangeScheduleModel?
    /// How many times Save has closed that sheet. The screen plays Save's haptic when it changes.
    public private(set) var scheduleSaves = 0

    /// What Pause program asks first. Nil when there is nothing to ask.
    public var pauseQuestion: PauseQuestion?
    /// What End program asks first. Nil when there is nothing to ask.
    public var endQuestion: EndQuestion?
    /// A pause, a resume or an end that could not be written. It is said on the screen: a write that fails never
    /// looks done.
    public var failure: StorageFailure?
    /// What the write that failed was: "Could not pause Pillars".
    public private(set) var failureTitle = ""

    /// The run this overview is of, as the last read found it. Home takes the overview off its path when the app
    /// is no longer on that run.
    private(set) var run: ProgramRun
    /// The run's finished workouts, as the last read found them: a done session's row reads them.
    private var workouts: [WorkoutRecord]
    private let program: Program
    private let storage: any ProgramsStorage & UnitsStorage
    private let today: () -> Day
    private let browse: () -> Void
    private let changed: () -> Void
    private let logger = Logger(subsystem: "com.cadre.apex", category: "ScreenModels")
    /// The run on the day it was last shown for.
    private var progress: RunProgress

    /// `today` is the day it is now; `browse` opens Programs; `changed` is called once a write to this run has
    /// gone through (it was paused, resumed or ended, or its schedule was saved): whoever holds the overview reads
    /// the run again, and shows it here (`show(_:)`) or takes the overview away.
    init(
        program: Program,
        run: ProgramRun,
        workouts: [WorkoutRecord],
        storage: any ProgramsStorage & UnitsStorage,
        today: @escaping () -> Day,
        browse: @escaping () -> Void,
        changed: @escaping () -> Void
    ) {
        self.program = program
        self.run = run
        self.workouts = workouts
        self.storage = storage
        self.today = today
        self.browse = browse
        self.changed = changed
        title = program.name
        let progress = RunProgress(run: run, of: program, on: today(), workouts: workouts)
        self.progress = progress
        content = ProgramContentModel(program: program, storage: storage, progress: progress)
    }

    /// Shows the run on the day it is now. The app calls it when it comes back from the background: the day
    /// changes under an app left open.
    public func refresh() {
        progress = RunProgress(run: run, of: program, on: today(), workouts: workouts)
        content.show(progress)
        // A choice starts next week: once no week follows the one the run is in, an open sheet has nothing to offer.
        if progress.hasWeekAhead {
            schedule?.show(progress)
        } else {
            schedule = nil
        }
    }

    /// Shows the run as a read just found it, with its finished workouts, on the day it is now: its pauses, the day
    /// its week opens on and what is done change while the overview is open.
    func show(_ run: ProgramRun, workouts: [WorkoutRecord]) {
        self.run = run
        self.workouts = workouts
        refresh()
    }

    /// The menu's "Browse programs": the way to Programs while a program is active.
    public func browsePrograms() {
        browse()
    }

    /// The menu's "Change schedule": opens its sheet, on the run as it stands on the day it is now. It writes
    /// nothing until the sheet's Save. With no week after the one the run is in it opens nothing.
    public func changeSchedule() {
        let progress = RunProgress(run: run, of: program, on: today())
        guard progress.hasWeekAhead else { return }
        schedule = ChangeScheduleModel(progress: progress, storage: storage, today: today) { [weak self] in
            self?.scheduleSaved()
        }
    }

    /// The sheet's Save went through: the sheet closes, and whoever holds the overview reads the run again.
    private func scheduleSaved() {
        schedule = nil
        scheduleSaves += 1
        changed()
    }

    /// The menu's "End program": asks first, about the run on the day it is now, and writes nothing until
    /// `confirmEnd()`.
    public func askToEnd() {
        endQuestion = EndQuestion(RunProgress(run: run, of: program, on: today()))
    }

    /// The dialog's "End Program": the run ends on the day it is now, which may not be the day the overview was
    /// opened. Ending is final (overview-decisions, turn 14). A paused run ends as any other.
    public func confirmEnd() {
        endQuestion = nil
        write("end") { try storage.endRun(on: today()) }
    }

    /// The menu's "Pause program": asks first, and writes nothing until `confirmPause()`.
    public func askToPause() {
        pauseQuestion = PauseQuestion()
    }

    /// The dialog's "Pause Program": the run is paused from the day it is now, until it is resumed (overview-
    /// decisions, turn 16: no set length).
    public func confirmPause() {
        pauseQuestion = nil
        write("pause") { try storage.pauseRun(on: today()) }
    }

    /// "Resume program", on the paused card and in the menu: the run is resumed on the day it is now, and what
    /// was left of it has its days again. It asks nothing first.
    public func resume() {
        write("resume") { try storage.resumeRun(on: today()) }
    }

    /// Makes a write to the run that a tap asked for, named by its verb. Gone through, whoever holds the overview
    /// is told. Failed, the failure is held for the screen to say, and nothing else changes.
    private func write(_ verb: String, _ work: () throws -> Void) {
        let title = "Could not \(verb) \(program.name)"
        if let failure = StorageFailure.writing(title, logger: logger, work) {
            failureTitle = title
            self.failure = failure
        } else {
            changed()
        }
    }
}

/// An overview is the screen it was opened as: Home's path holds the model itself.
extension ProgramOverviewModel: nonisolated Hashable {
    public nonisolated static func == (one: ProgramOverviewModel, other: ProgramOverviewModel) -> Bool {
        one === other
    }

    public nonisolated func hash(into hasher: inout Hasher) {
        hasher.combine(ObjectIdentifier(self))
    }
}
