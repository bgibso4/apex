import OSLog
import Observation
import Training

/// What a program's screen shows under its top card: Weeks or Progression, and the sheet a row of Progression
/// opens. One piece for the two screens of a program: its preview, and the overview of the one the app is on (the
/// preview is the overview in another state: overview-decisions, turn 11). The overview's has a run, and says where
/// each week, session and block stands on the day it is shown for.
@Observable public final class ProgramContentModel {
    /// Weeks or Progression. A program's screen opens on Weeks.
    public var tab = ProgramTab.weeks
    /// The weeks that are open to their sessions, by number. A preview opens with its first week open; with a run
    /// none is, the week it is in being listed above them (`thisWeek`).
    public private(set) var openWeeks: Set<Int>
    /// The sheet open over the screen. Nil when none is. The one value here that is stored though it follows from
    /// the run and the day: the screen binds to it. `show(_:)` keeps it in step.
    public var sheet: ProgramSheet?

    /// Shows a session's preview. Whoever holds the screens pushed over this one sets it.
    package var showSession: (SessionPreview) -> Void = { _ in }

    private let program: Program
    /// The est. 1RMs, or the failure of their read. Read once, when the screen opens: nothing in the app changes
    /// an est. 1RM while it is open.
    private let maxes: Loaded<[Exercise.ID: Double]>
    /// The run and the day everything below is shown for. Nil for a program with no run.
    private var progress: RunProgress?
    private let logger = Logger(subsystem: "com.cadre.apex", category: "ScreenModels")

    /// `progress` is where a run of the program stands. Nil for a program that is not the active one.
    package init(program: Program, storage: any ProgramsStorage, progress: RunProgress? = nil) {
        self.program = program
        self.progress = progress
        openWeeks = progress == nil ? [1] : []
        do {
            maxes = .loaded(try storage.estimatedMaxes())
        } catch {
            // Not "no est. 1RM": the screen shows the failure where Progression's lifts would be.
            let failure = StorageFailure(reason: String(describing: error))
            logger.error("The est. 1RMs could not be read: \(failure.reason, privacy: .public)")
            maxes = .failed(failure)
        }
    }

    /// Weeks: the sessions of the week the run is in, above every week. Nil with no run, and outside its weeks.
    public var thisWeek: [SessionLine]? {
        guard let progress, let week = progress.week else { return nil }
        return SessionLine.week(week, of: progress)
    }

    /// Weeks: at the right of This week while the run is paused and a session of the week has no day yet (APEX
    /// README, Program actions: "the week’s undone sessions are undated (“Dated when you resume”)"). Nil otherwise.
    public var thisWeekNote: String? {
        guard let progress, let week = progress.week else { return nil }
        let isUndated = progress.run.sessions(inWeek: week, of: program).contains { $0.day == nil }
        return isUndated ? "Dated when you resume" : nil
    }

    /// Weeks: every week of the program, under its block.
    public var blocks: [WeeksBlock] { WeeksBlock.all(of: program, progress: progress) }

    /// Progression: the main lifts in pounds from their est. 1RMs, or the failure of the read of those.
    public var progression: Loaded<ProgramProgression> {
        maxes.map { ProgramProgression(of: program, maxes: $0, progress: progress) }
    }

    /// Progression: the blocks. They do not come from the read of the est. 1RMs, so they stay when it fails.
    public var blockRows: [BlockRow] { BlockRow.all(of: blocks, progress: progress) }

    /// Shows the run on another day: the day changes under a screen left open. A sheet that is open was made for
    /// the day before, so it is made again, in place.
    package func show(_ progress: RunProgress) {
        self.progress = progress
        switch sheet {
        case .lift(let plan): open(lift: plan.id)
        case .block(let plan): open(block: plan.id)
        case nil: break
        }
    }

    /// A main lift's row: opens its sheet. An id that is no main lift's of this program opens nothing, and nothing
    /// opens when the est. 1RMs could not be read.
    public func open(lift id: Exercise.ID) {
        guard case .loaded(let maxes) = maxes, let lift = program.mainLifts.first(where: { $0.lift.id == id }) else {
            return
        }
        sheet = .lift(LiftPlan(of: lift, in: program, max: maxes[id], progress: progress))
    }

    /// A block's row: opens its plan.
    public func open(block id: BlockRow.ID) {
        sheet = BlockPlan(ofBlock: id, in: program, progress: progress).map(ProgramSheet.block)
    }

    /// A session's row: opens its preview. An id that is no session's opens nothing, and nothing opens when the
    /// est. 1RMs could not be read: a main lift's weight would be missing with nothing to say why.
    public func open(session id: SessionLine.ID) {
        guard let preview = preview(of: id) else { return }
        showSession(preview)
    }

    /// The preview of the session `id` names: with a run, on the day the run puts it; with none, of that week.
    func preview(of id: SessionLine.ID) -> SessionPreview? {
        guard case .loaded(let maxes) = maxes else { return nil }
        if let progress {
            let sessions = progress.run.sessions(inWeek: id.week, of: program)
            guard sessions.indices.contains(id.index) else { return nil }
            let scheduled = sessions[id.index]
            return SessionPreview(
                of: scheduled.session,
                inWeek: id.week,
                of: program,
                day: scheduled.day,
                today: progress.today,
                maxes: maxes
            )
        }
        let sessions = program.sessionsInOrder
        guard (1...program.weekCount).contains(id.week), sessions.indices.contains(id.index) else { return nil }
        return SessionPreview(
            of: sessions[id.index], inWeek: id.week, of: program, day: nil, today: nil, maxes: maxes)
    }

    /// Opens a week to its sessions, or closes it. Each week opens alone.
    public func toggle(week: Int) {
        openWeeks.formSymmetricDifference([week])
    }
}
