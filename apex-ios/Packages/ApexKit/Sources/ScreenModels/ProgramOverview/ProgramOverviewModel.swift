import Core
import Observation
import Training

/// The overview of the program the app is on: where its run stands, its weeks and its progression, and the
/// menu's way to Programs. Design: APEX README, "Lists, search, filters" › Program overview; overview-decisions,
/// turns 1 to 11.
@Observable public final class ProgramOverviewModel {
    /// The program's name.
    public let title: String
    /// Weeks and Progression, and the sheet a row opens.
    public let content: ProgramContentModel

    /// The top card.
    public var card: OverviewCard { OverviewCard(progress) }

    /// The run this overview is of. Home takes the overview off its path when the app is no longer on it.
    let run: ProgramRun
    private let program: Program
    private let today: () -> Day
    private let browse: () -> Void
    /// The run on the day it was last shown for.
    private var progress: RunProgress

    /// `today` is the day it is now; `browse` opens Programs.
    init(
        program: Program,
        run: ProgramRun,
        storage: any ProgramsStorage,
        today: @escaping () -> Day,
        browse: @escaping () -> Void
    ) {
        self.program = program
        self.run = run
        self.today = today
        self.browse = browse
        title = program.name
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
