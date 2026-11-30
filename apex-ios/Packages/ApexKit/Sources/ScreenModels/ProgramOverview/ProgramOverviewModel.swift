import Core
import OSLog
import Observation
import Training

/// The overview of the program the app is on: where its run stands, its weeks and its progression, and the
/// menu: End program, and the way to Programs. Design: APEX README, "Lists, search, filters" › Program overview
/// and Program actions; overview-decisions, turns 1 to 15.
@Observable public final class ProgramOverviewModel {
    /// The program's name.
    public let title: String
    /// Weeks and Progression, and the sheet a row opens.
    public let content: ProgramContentModel

    /// The top card.
    public var card: OverviewCard { OverviewCard(progress) }

    /// What End program asks first. Nil when there is nothing to ask.
    public var endQuestion: EndQuestion?
    /// An end that could not be written. It is said on the screen: an end that fails never looks done.
    public var failure: StorageFailure?
    public let failureTitle: String

    /// The run this overview is of. Home takes the overview off its path when the app is no longer on it.
    let run: ProgramRun
    private let program: Program
    private let storage: any ProgramsStorage
    private let today: () -> Day
    private let browse: () -> Void
    private let ended: () -> Void
    private let logger = Logger(subsystem: "com.cadre.apex", category: "ScreenModels")
    /// The run on the day it was last shown for.
    private var progress: RunProgress

    /// `today` is the day it is now; `browse` opens Programs; `ended` is called once this run has been ended.
    init(
        program: Program,
        run: ProgramRun,
        storage: any ProgramsStorage,
        today: @escaping () -> Day,
        browse: @escaping () -> Void,
        ended: @escaping () -> Void
    ) {
        self.program = program
        self.run = run
        self.storage = storage
        self.today = today
        self.browse = browse
        self.ended = ended
        title = program.name
        failureTitle = "Could not end \(program.name)"
        let progress = RunProgress(run: run, of: program, on: today())
        self.progress = progress
        content = ProgramContentModel(program: program, storage: storage, progress: progress)
    }

    /// Shows the run on the day it is now. The app calls it when it comes back from the background: the day
    /// changes under an app left open.
    public func refresh() {
        progress = RunProgress(run: run, of: program, on: today())
        content.show(progress)
    }

    /// The menu's "Browse programs": the way to Programs while a program is active.
    public func browsePrograms() {
        browse()
    }

    /// The menu's "End program": asks first, about the run on the day it is now, and writes nothing until
    /// `confirmEnd()`.
    public func askToEnd() {
        endQuestion = EndQuestion(RunProgress(run: run, of: program, on: today()))
    }

    /// The dialog's "End Program": the run ends on the day it is now, which may not be the day the overview was
    /// opened. Ending is final (overview-decisions, turn 14).
    public func confirmEnd() {
        endQuestion = nil
        do {
            try storage.endRun(on: today())
        } catch {
            let failure = StorageFailure(reason: String(describing: error))
            logger.error("\(self.failureTitle, privacy: .public): \(failure.reason, privacy: .public)")
            self.failure = failure
            return
        }
        ended()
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
