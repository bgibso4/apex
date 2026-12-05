import Core
import Foundation
import OSLog
import Observation
import Training

/// The Progress tab's model: one read, History's and the run as Home has it, and the page of it the chip and the
/// arrows pick (plan 2026-12-02-progress). It stores nothing and changes nothing.
@Observable public final class ProgressModel {
    /// The page, or the failure of the read it comes from: never an empty page. Nil until the tab is first shown:
    /// launching the app does not pay for History's read.
    public private(set) var page: Loaded<ProgressPage>?
    /// 6M is the chip first shown (turn 7).
    public private(set) var chip = ProgressChip.sixMonths
    /// What the page slides in on, and from which side (motion 23a).
    public private(set) var turns = PeriodTurns()
    /// Recent PRs shows every row (17c, 28a).
    public private(set) var recordsOpen = false
    /// What is pushed over the tab.
    public var path: [ProgressDestination] = []
    /// The Past programs section at the foot (decisions 2026-12-04-past-programs, p1): the latest past program's
    /// card and its All past programs row, read with the page. Nil until the tab is first shown.
    public private(set) var pastPrograms: PastProgramsModel?
    /// Makes a workout's Session detail: Home's, which knows where That day reads from.
    var sessionDetail: ((UUID) -> SessionDetailModel)?
    /// Makes a lift's Exercise detail: `ProgramsModel.exerciseDetail(of:)`, the Workout tab's too.
    var exerciseDetail: ((Exercise) -> ExerciseDetailModel)?
    /// Makes All exercises over the same storage (`ProgramsModel.allExercises()`).
    var makeAllExercises: (() -> AllExercisesModel)?
    /// Makes Past programs over the same storage, their summaries' Recovery from Home's source (`AppModel`).
    var makePastPrograms: (() -> PastProgramsModel)?

    /// What Home's read knows that History's does not.
    struct Source {
        let today: Day
        /// The run the app is on.
        let active: RunProgress?
        /// The run that ended last, while none is on.
        let lastEnded: RunProgress?
        let weekOpens: Weekday
        /// The app's programs with Ben's edits of their exercises (`ExerciseCatalog`), as Home's read found them.
        let programs: [Program]
    }

    private let storage: any HistoryStorage & UnitsStorage
    private let source: () -> Source
    private var history: Loaded<ProgressHistory>?
    /// Which of the chip's pages, 0 the latest.
    private var index = 0
    private var isStale = true
    private static let logger = Logger(subsystem: "com.cadre.apex", category: "ScreenModels")

    /// The rows of Recent PRs shown at first (Locked "Recent PRs": "Three rows, then expand in place").
    private static let recordsAtRest = 3

    init(storage: any HistoryStorage & UnitsStorage, source: @escaping () -> Source) {
        self.storage = storage
        self.source = source
    }

    /// The rows of Recent PRs on the screen: three, or every one once open.
    public var shownRecords: [RecentRecord] {
        guard case .loaded(let page) = page else { return [] }
        return recordsOpen ? page.records : Array(page.records.prefix(Self.recordsAtRest))
    }

    /// The card's foot: "Show all 14", "Show fewer" once open; nil with three rows or fewer (27a).
    public var recordsFoot: String? {
        guard case .loaded(let page) = page, page.records.count > Self.recordsAtRest else { return nil }
        return recordsOpen ? "Show fewer" : "Show all \(page.records.count)"
    }

    /// At the right of Recent PRs' label once open: Show fewer (28a).
    public var recordsHeader: String? { recordsOpen ? recordsFoot : nil }

    /// A chip tapped: its latest page (turn 14: "Switching chips returns to the latest period").
    public func pick(_ chip: ProgressChip) {
        guard chip != self.chip else { return }
        self.chip = chip
        show(0)
    }

    /// ‹: the period before this one.
    public func back() {
        guard case .loaded(let page) = page, page.canGoBack else { return }
        turns.turn(back: true)
        show(index + 1)
    }

    /// ›: the period after this one.
    public func forward() {
        guard case .loaded(let page) = page, page.canGoForward else { return }
        turns.turn(back: false)
        show(index - 1)
    }

    /// Show all N, and Show fewer.
    public func toggleRecords() { recordsOpen.toggle() }

    /// The All exercises card: pushes All exercises.
    public func openAllExercises() {
        guard let exercises = makeAllExercises?() else { return }
        exercises.opens = { [weak self] in self?.open($0) }
        exercises.opensArchived = { [weak self, weak exercises] in
            guard let exercises else { return }
            self?.path.append(.archivedExercises(exercises))
        }
        path = [.allExercises(exercises)]
    }

    /// The Past programs card's body: the latest past program's summary.
    public func openLatestProgram() {
        guard let past = pastPrograms, let latest = past.latest else { return }
        past.open(latest)
    }

    /// The card's All past programs row: the page.
    public func openPastPrograms() {
        guard let past = pastPrograms else { return }
        path.append(.pastPrograms(past))
    }

    /// A lift's tile: its Exercise detail, its rows opening Session detail and its Show all rows its own pages
    /// (plan 2026-12-02-exercise-detail, rule 6).
    public func open(_ tile: LiftTile) { open(tile.exercise) }

    /// A Recent PRs row: the workout that set it, its Session detail pushed on the tab's path.
    public func open(_ record: RecentRecord) {
        record.workout.map { openSession($0) }
    }

    /// An exercise's Exercise detail: a lift's tile's, and All exercises' rows'.
    private func open(_ exercise: Exercise) {
        exerciseDetail?(exercise).push(
            onto: { [weak self] in self?.path.append(.exercise($0, $1)) },
            openingSessions: { [weak self] in self?.openSession($0, at: $1) })
    }

    /// Storage changed (the bell), or the day may have: read again when next shown, and so does what is pushed.
    public func storageChanged() {
        isStale = true
        for case .allExercises(let exercises) in path { exercises.storageChanged() }
        for case .exercise(let detail, nil) in path { detail.storageChanged() }
        for case .sessionDetail(let detail) in path { detail.storageChanged() }
        for case .pastPrograms(let past) in path { past.storageChanged() }
    }

    /// Pushes Session detail; deleted there, it leaves the path.
    private func openSession(_ id: UUID, at exercise: Exercise.ID? = nil) {
        guard let detail = sessionDetail?(id), detail.page != .loaded(nil) else { return }
        detail.focus = exercise
        detail.leave = { [weak self, weak detail] in
            self?.path.removeAll { if case .sessionDetail(let shown) = $0 { shown === detail } else { false } }
        }
        detail.showExercise = { [weak self] in self?.open($0) }
        path.append(.sessionDetail(detail))
    }

    /// The tab is shown: read if it never was, and again if storage changed since.
    public func appear() {
        guard isStale else { return }
        isStale = false
        let source = source()
        history = Self.read(storage, source.programs, source)
        readPastPrograms()
        show(index)
    }

    /// Past programs, read again with the page; its summaries pushed on the tab's path, their rows opening Exercise
    /// detail. A page of it already pushed keeps its own model, which reads again when it is next shown. Stated debt:
    /// its PR counts read History a second time beside the tab's own read, fine at hundreds of workouts; hand it the
    /// tab's entries if that ever shows.
    private func readPastPrograms() {
        guard let past = makePastPrograms?() else { return }
        past.opens = { [weak self] summary in
            summary.showExercise = { self?.open($0) }
            self?.path.append(.summary(summary))
        }
        pastPrograms = past
    }

    /// A new page closes Recent PRs, as the demo does.
    private func show(_ index: Int) {
        recordsOpen = false
        page = history?.map { ProgressPage($0, chip: chip, index: index) }
        // The page asked for may be gone after a read: the arrows count from the one shown.
        if case .loaded(let page) = page { self.index = page.index } else { self.index = index }
    }

    static func read(
        _ storage: any HistoryStorage & UnitsStorage, _ programs: [Program], _ source: Source
    ) -> Loaded<ProgressHistory> {
        .reading("Progress", logger: logger) {
            let history = try storage.history()
            return ProgressHistory(
                entries: try HistoryEntry.entries(of: history, programs: programs),
                history: history.runs,
                programs: programs,
                today: source.today,
                active: source.active,
                lastEnded: source.lastEnded,
                weekOpens: source.weekOpens,
                measures: Measures(try storage.units())
            )
        }
    }
}
