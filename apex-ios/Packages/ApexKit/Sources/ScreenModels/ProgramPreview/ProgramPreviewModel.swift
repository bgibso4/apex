import Core
import OSLog
import Observation
import Training

/// The preview of a program that is not the active one: what it is, its weeks and its progression (`content`), and
/// Start.
/// Design: APEX README, "Lists, search, filters" › Program preview; overview-decisions, turns 11 to 13.
@Observable public final class ProgramPreviewModel {
    /// The program's name.
    public let title: String
    /// The top card: the goal, the one line, its focus, a bar per week with no progress, the week's days, Weeks and
    /// Level.
    public let goal: String
    public let line: String
    /// The program's focus as Programs' card shows it.
    public let focus: [String]
    public let bars: [ProgramCard.Block]
    public let days: [DayTile]
    public let stats: [Stat]
    /// Weeks and Progression, and the sheet a row opens.
    public let content: ProgramContentModel

    /// What Start asks first, while another program is active. Nil when there is nothing to ask.
    public var question: StartQuestion?
    /// The est. 1RM Start asks for, while one of the program's main lifts has none (e4a): one lift at a time, in
    /// the program's order. ✕ (nil) starts nothing.
    public var asking: SetMaxModel?
    /// A Start that failed, in its read or its write. It is said on the screen: a start that fails never looks
    /// done.
    public var failure: StorageFailure?
    public let failureTitle: String

    private let program: Program
    private let catalog: [Program]
    private let storage: any ProgramsStorage & ExercisesStorage & UnitsStorage
    private let today: () -> Day
    private let started: () -> Void
    private var hasStarted = false
    private let logger = Logger(subsystem: "com.cadre.apex", category: "ScreenModels")

    /// `catalog` names the program a run is of; `today` is the day it is now; `started` is called once, when this
    /// program has been started.
    init(
        program: Program,
        catalog: [Program],
        storage: any ProgramsStorage & ExercisesStorage & UnitsStorage,
        today: @escaping () -> Day,
        started: @escaping () -> Void
    ) {
        self.program = program
        self.catalog = catalog
        self.storage = storage
        self.today = today
        self.started = started
        title = program.name
        goal = program.goal
        line = program.line
        focus = program.focusTags
        bars = ProgramCard.Block.all(of: program, progress: nil)
        days = DayTile.week(of: program)
        stats = [
            Stat(value: String(program.weekCount), label: "Weeks"),
            Stat(value: program.level, label: "Level"),
        ]
        content = ProgramContentModel(program: program, storage: storage)
        failureTitle = "Could not start \(program.name)"
    }

    /// "Start program". With another program active it asks first, and writes nothing until `confirmStart()`. Then,
    /// or at once with none active, it asks for each main lift with no est. 1RM (`asking`), and begins after the
    /// last. While a lift is being asked for it does nothing.
    public func start() {
        guard asking == nil else { return }
        attempt {
            guard let run = try storage.currentRun() else { return try askOrBegin() }
            question = StartQuestion(
                ending: catalog.first { $0.id == run.programID }?.name, starting: program.name)
        }
    }

    /// The alert's "Start": asks for each main lift with no est. 1RM, then ends the program the app is on and starts
    /// this one. Nothing ends until the last ✓.
    public func confirmStart() {
        question = nil
        guard asking == nil else { return }
        attempt(askOrBegin)
    }

    /// Asks for the first main lift with no est. 1RM, or, with none missing, begins and closes the sheet. A failure
    /// after a ✓ goes back to the sheet, which stays, never to an alert on a sheet that is closing.
    private func askOrBegin() throws {
        let maxes = try storage.estimatedMaxes()
        guard let lift = program.mainLifts.map(\.lift).first(where: { maxes[$0.id] == nil }) else {
            try begin()
            asking = nil
            return
        }
        let measures = Measures(try storage.units())
        asking = SetMaxModel(asking: lift, for: program, measures: measures, storage: storage) { [weak self] in
            guard let self else { return nil }
            return StorageFailure.writing(failureTitle, logger: logger, askOrBegin)
        }
    }

    /// The run begins the day Start is tapped, which may not be the day the preview was opened.
    private func begin() throws {
        try storage.startRun(of: program.id, on: today())
        hasStarted = true
        started()
    }

    /// Once this program has been started nothing starts it again: a second tap is not a second run.
    private func attempt(_ work: () throws -> Void) {
        guard !hasStarted else { return }
        if let failure = StorageFailure.writing(failureTitle, logger: logger, work) {
            self.failure = failure
        }
    }
}

/// A preview is the screen it was opened as: Home's path holds the model itself, and two previews of one program
/// are two screens.
extension ProgramPreviewModel: nonisolated Hashable {
    public nonisolated static func == (one: ProgramPreviewModel, other: ProgramPreviewModel) -> Bool {
        one === other
    }

    public nonisolated func hash(into hasher: inout Hasher) {
        hasher.combine(ObjectIdentifier(self))
    }
}
