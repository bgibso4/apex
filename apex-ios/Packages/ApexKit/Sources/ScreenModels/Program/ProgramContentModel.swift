import OSLog
import Observation
import Training

/// What a program's screen shows under its top card: Weeks or Progression, and the sheet a row of Progression
/// opens. One piece for the two screens of a program: its preview, and the overview of the one the app is on (the
/// preview is the overview in another state: overview-decisions, turn 11).
@Observable public final class ProgramContentModel {
    /// Weeks or Progression. A program's screen opens on Weeks.
    public var tab = ProgramTab.weeks
    /// Weeks: every week of the program, under its block.
    public let blocks: [WeeksBlock]
    /// The weeks that are open to their sessions, by number. The first is open when the screen opens.
    public private(set) var openWeeks: Set<Int> = [1]
    /// Progression: the main lifts in pounds from their est. 1RMs, or the failure of the read of those. Read once,
    /// when the screen opens: nothing in the app changes an est. 1RM while it is open.
    public let progression: Loaded<ProgramProgression>
    /// The sheet open over the screen. Nil when none is.
    public var sheet: ProgramSheet?

    private let program: Program
    /// The est. 1RMs Progression was made from, so a lift's sheet reads what its row reads. Nil when their read
    /// failed.
    private let maxes: [Lift.ID: Double]?
    private let logger = Logger(subsystem: "com.cadre.apex", category: "ScreenModels")

    init(program: Program, storage: any ProgramsStorage) {
        self.program = program
        blocks = WeeksBlock.all(of: program)
        do {
            let maxes = try storage.estimatedMaxes()
            self.maxes = maxes
            progression = .loaded(ProgramProgression(of: program, maxes: maxes))
        } catch {
            // Not "no est. 1RM": the screen shows the failure where Progression would be.
            let failure = StorageFailure(reason: String(describing: error))
            logger.error("The est. 1RMs could not be read: \(failure.reason, privacy: .public)")
            maxes = nil
            progression = .failed(failure)
        }
    }

    /// A main lift's row: opens its sheet. An id that is no main lift's of this program opens nothing.
    public func open(lift id: Lift.ID) {
        guard let maxes, let lift = program.mainLifts.first(where: { $0.lift.id == id }) else { return }
        sheet = .lift(LiftPlan(of: lift, in: program, max: maxes[id]))
    }

    /// A block's row: opens its plan.
    public func open(block id: WeeksBlock.ID) {
        sheet = BlockPlan(ofBlock: id, in: program).map(ProgramSheet.block)
    }

    /// Opens a week to its sessions, or closes it. Each week opens alone.
    public func toggle(week: Int) {
        openWeeks.formSymmetricDifference([week])
    }
}
