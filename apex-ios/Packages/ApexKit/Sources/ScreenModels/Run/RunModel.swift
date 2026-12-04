import Core
import Foundation
import OSLog
import Observation
import Training

/// The Run tab's model: one read of the logged runs and the units, and the page made of them (plan
/// 2026-12-03-run-tab). It reads when the tab is shown, and again when storage changed since. Log a run, a run's
/// detail sheet, Edit run and Delete run open from it, and Runs and Trends are pushed on its path.
@Observable public final class RunModel {
    /// The page, or the failure of the read it comes from: never an empty page. Nil until the tab is first shown:
    /// launching the app does not pay for the read.
    public private(set) var page: Loaded<RunPage>?
    /// Log a run or Edit run, while its sheet is open.
    public var logging: RunFormModel?
    /// The run whose detail sheet is open.
    public var detail: RunDetail?
    /// Delete run's question is up.
    public var isAskingToDelete = false
    /// A delete that failed, said over the detail sheet, which stays.
    public var failure: StorageFailure?
    /// Runs kept from a sheet: the success haptic plays on each (as Home's check-in).
    public private(set) var saves = 0
    /// What the write that made the page did: Recent runs moves by it (u3, u4). Nil after a plain read or an edit.
    public private(set) var change: RunChange?
    /// The tab's pushed pages.
    public var path: [RunDestination] = []
    /// The sheets have all gone, this many times: the tab's held page is let go then, so what a sheet wrote moves
    /// on the tab after its close (u3, u4), wherever the sheets are presented from.
    public private(set) var sheetsClosed = 0
    /// Whoever opened the sheet up from outside the tab, told once the last sheet has gone (History reads again).
    private var whenClosed: (() -> Void)?

    /// What the page was made of: the sheets open on it.
    private var runs: [LoggedRun] = []
    private var measures = Measures.standard

    private let storage: any RunLogStorage & UnitsStorage & HistoryStorage
    private let today: () -> Day
    /// The app's programs and where they stand: Trends' Program pages are Progress's, from the same read.
    private let programs: [Program]
    private let source: () -> ProgressModel.Source
    private var isStale = true
    private static let logger = Logger(subsystem: "com.cadre.apex", category: "ScreenModels")

    init(
        storage: any RunLogStorage & UnitsStorage & HistoryStorage,
        today: @escaping () -> Day,
        programs: [Program],
        source: @escaping () -> ProgressModel.Source
    ) {
        self.storage = storage
        self.today = today
        self.programs = programs
        self.source = source
    }

    /// The tab is shown: read if it never was, and again if storage changed since.
    public func appear() {
        guard isStale else { return }
        isStale = false
        change = nil
        var read: (runs: [LoggedRun], measures: Measures)?
        page = .reading("Run", logger: Self.logger) { [storage, today] in
            let runs = try storage.loggedRuns()
            let measures = Measures(try storage.units())
            read = (runs, measures)
            return RunPage(runs, today: today(), measures: measures)
        }
        if let read { (runs, measures) = read }
    }

    /// Show all: Runs.
    public func showAll() { path.append(.runs) }

    /// A trend tile: Trends, over the runs read and the program runs read now (Progress's read).
    public func openTrends() {
        let programRuns = ProgressModel.read(storage, programs, source()).map(\.runs)
        path.append(.trends(RunTrendsModel(runs: runs, programRuns: programRuns, today: today(), measures: measures)))
    }

    /// Log a run: the sheet, on today.
    public func openLog() {
        logging = form(editing: nil)
    }

    /// A row: its run's detail sheet.
    public func open(_ id: UUID) {
        detail = runs.first { $0.id == id }.map { RunDetail($0, today: today(), measures: measures) }
    }

    /// A run's detail sheet opened from outside the tab (History's run row): the runs read if they never were or
    /// storage changed since, then the run opened; `closed` once the last sheet it leads to has gone.
    public func show(_ id: UUID, then closed: @escaping () -> Void) {
        appear()
        open(id)
        whenClosed = detail == nil ? nil : closed
    }

    /// A sheet has gone (its presentation's dismiss). Unless another took its place (Edit run, from the detail), the
    /// sheets have all gone.
    public func sheetClosed() {
        guard logging == nil, detail == nil else { return }
        sheetsClosed += 1
        let closed = whenClosed
        whenClosed = nil
        closed?()
    }

    /// The detail sheet's ••• › Edit run: the detail closes, Edit run opens on the run.
    public func edit() {
        guard let id = detail?.id, let run = runs.first(where: { $0.id == id }) else { return }
        detail = nil
        logging = form(editing: run)
    }

    /// ••• › Delete run: the question.
    public func askToDelete() { isAskingToDelete = true }

    /// Delete Run: the run goes and its sheet closes; a failure is said over it.
    public func delete() {
        guard let id = detail?.id else { return }
        failure = StorageFailure.writing("Delete run", logger: Self.logger) { try storage.deleteRun(id) }
        guard failure == nil else { return }
        detail = nil
        reread(after: .deleted(id))
    }

    /// Storage changed (the bell), or the day may have: read again when next shown.
    public func storageChanged() { isStale = true }

    private func form(editing run: LoggedRun?) -> RunFormModel {
        let what = run == nil ? "Log a run" : "Edit run"
        return RunFormModel(editing: run, today: today(), measures: measures) { [weak self] kept in
            guard let self else { return nil }
            let failure = StorageFailure.writing(what, logger: Self.logger) { try storage.saveRun(kept) }
            if failure == nil {
                logging = nil
                saves += 1
                reread(after: run == nil ? .added(kept.id) : nil)
            }
            return failure
        }
    }

    /// After a write: the page again now, not at the next appear, and what the write did.
    private func reread(after change: RunChange?) {
        isStale = true
        appear()
        self.change = change
    }
}
