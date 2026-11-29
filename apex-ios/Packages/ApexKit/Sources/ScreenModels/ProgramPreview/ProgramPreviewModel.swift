import Core
import OSLog
import Observation
import Training

/// The preview of a program that is not the active one: what it is, its weeks, and Start.
/// Design: APEX README, "Lists, search, filters" › Program preview; overview-decisions, turns 11 to 13.
@Observable public final class ProgramPreviewModel {
    /// The program's name.
    public let title: String
    /// The top card: the goal, the one line, a bar per week with no progress, the week's days, Weeks and Level.
    public let goal: String
    public let line: String
    public let bars: [ProgramCard.Block]
    public let days: [DayTile]
    public let stats: [Stat]
    /// Weeks: every week of the program, under its block.
    public let blocks: [PreviewBlock]
    /// The weeks that are open to their sessions, by number. The first is open when the preview opens.
    public private(set) var openWeeks: Set<Int> = [1]

    /// What Start asks first, while another program is active. Nil when there is nothing to ask.
    public var question: StartQuestion?
    /// A Start that failed, in its read or its write. It is said on the screen: a start that fails never looks
    /// done.
    public var failure: StorageFailure?
    public let failureTitle: String

    private let program: Program
    private let catalog: [Program]
    private let storage: any ProgramsStorage
    private let today: () -> Day
    private let started: () -> Void
    private var hasStarted = false
    private let logger = Logger(subsystem: "com.cadre.apex", category: "ScreenModels")

    /// `catalog` names the program a run is of; `today` is the day it is now; `started` is called once, when this
    /// program has been started.
    init(
        program: Program,
        catalog: [Program],
        storage: any ProgramsStorage,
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
        bars = ProgramCard.Block.all(of: program, done: nil, current: nil)
        days = DayTile.week(of: program)
        stats = [
            Stat(value: String(program.weekCount), label: "Weeks"),
            Stat(value: program.level, label: "Level"),
        ]
        blocks = PreviewBlock.all(of: program)
        failureTitle = "Could not start \(program.name)"
    }

    /// Opens a week to its sessions, or closes it. Each week opens alone.
    public func toggle(week: Int) {
        openWeeks.formSymmetricDifference([week])
    }

    /// "Start program". With no program active it starts this one. With one active it asks first, and writes
    /// nothing until `confirmStart()`.
    public func start() {
        attempt {
            guard let run = try storage.currentRun() else { return try begin() }
            question = StartQuestion(
                ending: catalog.first { $0.id == run.programID }?.name, starting: program.name)
        }
    }

    /// The alert's "Start": ends the program the app is on and starts this one.
    public func confirmStart() {
        question = nil
        attempt(begin)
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
        do {
            try work()
        } catch {
            let failure = StorageFailure(reason: String(describing: error))
            logger.error("\(self.failureTitle, privacy: .public): \(failure.reason, privacy: .public)")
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
