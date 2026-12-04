import Core
import Foundation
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
    /// Shows the Session detail of the finished workout with this id. Whoever holds the screens pushed over this
    /// one sets it.
    package var showWorkout: (UUID) -> Void = { _ in }
    /// Reads the app's finished workouts as History knows them, for the So far of the block the run is in and the
    /// Accessories sheet's weights. Whoever holds the overview sets it; with none, a block's sheet has no So far and
    /// the Accessories sheet no weights.
    package var readHistory: (() throws -> [HistoryEntry])?

    private let program: Program
    /// The est. 1RMs, or the failure of their read. Read once, when the screen opens: nothing in the app changes
    /// an est. 1RM while it is open.
    private let maxes: Loaded<[Exercise.ID: Double]>
    /// The units every weight here is shown in, read with the est. 1RMs (the standard ones when their own read
    /// fails, logged).
    private let measures: Measures
    /// The run and the day everything below is shown for. Nil for a program with no run.
    private var progress: RunProgress?
    private let logger = Logger(subsystem: "com.cadre.apex", category: "ScreenModels")

    /// `progress` is where a run of the program stands. Nil for a program that is not the active one.
    package init(program: Program, storage: any ProgramsStorage & UnitsStorage, progress: RunProgress? = nil) {
        self.program = program
        self.progress = progress
        openWeeks = progress == nil ? [1] : []
        // A failure is not "no est. 1RM": the screen shows it where Progression's lifts would be.
        maxes = storage.readEstimatedMaxes(logger: logger)
        measures = storage.readMeasures(logger: logger)
    }

    /// Weeks: the sessions of the week the run is in, above every week. Nil with no run, and outside its weeks.
    public var thisWeek: [SessionLine]? {
        guard let progress, let week = progress.week else { return nil }
        return SessionLine.week(week, of: progress)
    }

    /// Weeks: at the right of This week, how many of its sessions are done, "2 of 5 done" (the overview demo); in
    /// its place, while the run is paused and a session of the week has no day yet, "Dated when you resume" (APEX
    /// README, Program actions: "the week’s undone sessions are undated (“Dated when you resume”)"). Nil with no
    /// run, and outside its weeks.
    public var thisWeekNote: String? {
        guard let progress, let week = progress.week else { return nil }
        let isUndated = progress.run.sessions(inWeek: week, of: program).contains { $0.day == nil }
        return isUndated ? "Dated when you resume" : "\(SessionLine.week(week, of: progress).doneOfAll) done"
    }

    /// Weeks: every week of the program, under its block.
    public var blocks: [WeeksBlock] { WeeksBlock.all(of: program, progress: progress) }

    /// Progression: the main lifts' weights from their est. 1RMs in the Weight setting's unit, or the failure of
    /// the read of those.
    public var progression: Loaded<ProgramProgression> {
        maxes.map { ProgramProgression(of: program, maxes: $0, progress: progress, measures: measures) }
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
        case .accessories: openAccessories()
        case nil: break
        }
    }

    /// A main lift's row: opens its sheet. An id that is no main lift's of this program opens nothing, and nothing
    /// opens when the est. 1RMs could not be read.
    public func open(lift id: Exercise.ID) {
        guard case .loaded(let maxes) = maxes, let lift = program.mainLifts.first(where: { $0.lift.id == id }) else {
            return
        }
        sheet = .lift(LiftPlan(of: lift, in: program, max: maxes[id], progress: progress, measures: measures))
    }

    /// A block's row: opens its plan, and for the block the run is in its So far.
    public func open(block id: BlockRow.ID) {
        sheet = BlockPlan(ofBlock: id, in: program, progress: progress, entries: entries(forBlock: id))
            .map(ProgramSheet.block)
    }

    /// Progression's Accessories row: opens its sheet, with what the run lifted of each (a preview's has the plan
    /// alone).
    public func openAccessories() {
        sheet = .accessories(
            AccessoriesPlan(of: program, progress: progress, entries: history() ?? [], measures: measures))
    }

    /// The history So far is made from, read only for a block the run has reached: the one it is in or one behind.
    private func entries(forBlock id: BlockRow.ID) -> [HistoryEntry]? {
        guard let current = progress?.block, id <= current else { return nil }
        return history()
    }

    /// The app's finished workouts, read only with a run. A read that fails leaves out what is made from it and is
    /// logged: the plan is not made from it, and stays.
    private func history() -> [HistoryEntry]? {
        guard let readHistory, progress != nil else { return nil }
        do {
            return try readHistory()
        } catch {
            logger.error("The history could not be read: \(error, privacy: .public)")
            return nil
        }
    }

    /// A session's row: opens its preview, or, for a session done, its workout's Session detail (Ben, 2026-12-01:
    /// "only for the completed workouts"). An id that is no session's opens nothing. When the est. 1RMs could not
    /// be read the preview still opens, and says the failure where the session would be laid out.
    public func open(session id: SessionLine.ID) {
        if let workout = workout(of: id) {
            showWorkout(workout)
            return
        }
        guard let preview = preview(of: id) else { return }
        showSession(preview)
    }

    /// The finished workout that did the session `id` names, as its row reads it. Nil with no run.
    private func workout(of id: SessionLine.ID) -> UUID? {
        guard let progress else { return nil }
        return SessionLine.week(id.week, of: progress).first { $0.id == id }?.workout
    }

    /// The preview of the session `id` names: with a run, on the day the run puts it; with none, of that week.
    private func preview(of id: SessionLine.ID) -> SessionPreview? {
        if let progress {
            let sessions = progress.run.sessions(inWeek: id.week, of: program)
            guard sessions.indices.contains(id.index) else { return nil }
            let scheduled = sessions[id.index]
            return SessionPreview(
                of: scheduled.session,
                inWeek: id.week,
                day: scheduled.day,
                in: progress,
                maxes: maxes,
                measures: measures)
        }
        let sessions = program.sessionsInOrder
        guard (1...program.weekCount).contains(id.week), sessions.indices.contains(id.index) else { return nil }
        return SessionPreview(
            of: sessions[id.index],
            inWeek: id.week,
            of: program,
            day: nil,
            today: nil,
            maxes: maxes,
            measures: measures)
    }

    /// Opens a week to its sessions, or closes it. Each week opens alone.
    public func toggle(week: Int) {
        openWeeks.formSymmetricDifference([week])
    }
}
