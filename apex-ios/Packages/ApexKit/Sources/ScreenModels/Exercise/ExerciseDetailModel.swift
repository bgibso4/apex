import Core
import Foundation
import OSLog
import Observation
import Training

/// Exercise detail's model: one read, History's and the run as Home has it (Progress's), and the period the chip
/// and the arrows pick (plan 2026-12-02-exercise-detail). It stores nothing and changes nothing; the bell marks it
/// stale and it reads again when next shown, as Progress does.
@Observable public final class ExerciseDetailModel: Identifiable {
    /// The exercise's name: the page's title, whatever its read did.
    public let title: String
    /// "Legs": the body parts it trains, the line under the large title. Equipment waits for the exercise library
    /// (NEEDS BEN 2).
    public let subheader: String
    /// The page, or the failure of the read it comes from: never an empty page.
    public private(set) var page: Loaded<ExerciseDetailPage>
    /// 6M is the chip first shown, as Progress's.
    public private(set) var chip = ProgressChip.sixMonths
    /// What the period's label and card slide in on, and from which side, as Progress's (motion 23a).
    public private(set) var turns = PeriodTurns()
    /// "What is est. 1RM?" open in place (turn 8a).
    public var explanationOpen = false
    /// Whoever pushed the page opens a workout's Session detail.
    package var openSession: (UUID) -> Void = { _ in }
    /// The Rep records page's History, narrowed to one count by its menu; nil is All reps.
    public var recordsReps: Int?
    /// The day it was archived, read with the page; nil while it is in the lists.
    public private(set) var archivedOn: Day?
    /// Archive's question is open (the demo's sheet: its line, Archive <name>, Cancel).
    public var isAskingToArchive = false
    /// Archive or Unarchive that failed, while it is said.
    public var writeFailure: StorageFailure?
    /// Whoever pushed the page pushes it, or its Rep records or Sessions page over it (nil is the page itself).
    private var push: (ExerciseDetailModel, Subpage?) -> Void = { _, _ in }

    /// A page of the exercise's own, behind a card's Show all (exercise turn 9: never expanded in place).
    public nonisolated enum Subpage: Hashable, Sendable {
        case records, sessions
    }

    private let exercise: Exercise
    private let storage: any HistoryStorage & ExercisesStorage
    private let programs: [Program]
    private let source: () -> ProgressModel.Source
    private var history: Loaded<ProgressHistory>
    private var isMainLift: Bool
    /// Which of the chip's pages, 0 the latest.
    private var index = 0
    private var isStale = false
    private static let logger = Logger(subsystem: "com.cadre.apex", category: "ScreenModels")

    init(
        exercise: Exercise,
        storage: any HistoryStorage & ExercisesStorage,
        programs: [Program],
        source: @escaping () -> ProgressModel.Source
    ) {
        self.exercise = exercise
        self.storage = storage
        self.programs = programs
        self.source = source
        title = exercise.name
        subheader = BodyPart.allCases.filter(exercise.bodyParts.contains).map(\.name).joined(separator: " · ")
        let now = source()
        let isMainLift = Self.isMainLift(exercise, on: now.active?.program, of: programs)
        let (history, archivedOn) = Self.read(exercise, storage, programs, now)
        self.isMainLift = isMainLift
        self.history = history
        self.archivedOn = archivedOn
        page = history.map {
            ExerciseDetailPage(of: exercise, isMainLift: isMainLift, in: $0, chip: .sixMonths, index: 0)
        }
    }

    /// "Archived Nov 11", under the small title while it is archived (the demo's).
    public var archivedLine: String? { archivedOn?.archivedLine }

    /// The menu's Archive reads Unarchive while it is archived.
    public var isArchived: Bool { archivedOn != nil }

    /// Pushes the page on a tab: `push` puts it, and its Show all pages, on the tab's path, and its rows open
    /// `openSession`, the tab's Session detail.
    package func push(
        onto push: @escaping (ExerciseDetailModel, Subpage?) -> Void,
        openingSessions openSession: @escaping (UUID) -> Void
    ) {
        self.push = push
        self.openSession = openSession
        push(self, nil)
    }

    /// A chip tapped: its latest page.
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

    /// A row of Sessions or of the rep records: its workout's Session detail.
    public func open(_ session: ExerciseSession) { openSession(session.workoutID) }

    /// A rep record: the workout that set it.
    public func open(_ record: RepRecords.Record) { openSession(record.workoutID) }

    /// Rep records' Show all.
    public func showAllRecords() { push(self, .records) }

    /// Sessions' Show all.
    public func showAllSessions() { push(self, .sessions) }

    /// ••• Archive: asked first.
    public func askToArchive() { isAskingToArchive = true }

    /// Archive confirmed: archived today, and the page stays, saying so (the demo's).
    public func archive() {
        isAskingToArchive = false
        write("Archive exercise") { try storage.archive(exercise.id, on: source().today) }
    }

    /// ••• Unarchive: back in the lists at once, asked nothing (the demo's).
    public func unarchive() {
        write("Unarchive exercise") { try storage.unarchive(exercise.id) }
    }

    /// Storage changed (the bell), or the day may have: read again when next shown.
    public func storageChanged() { isStale = true }

    /// The page is shown: read again if storage changed since the last read.
    public func appear() {
        guard isStale else { return }
        reload()
    }

    /// A write he asked for, then the page read again at once: its own writes do not wait to be shown again.
    private func write(_ title: String, _ write: () throws -> Void) {
        writeFailure = .writing(title, logger: Self.logger, write)
        if writeFailure == nil { reload() }
    }

    private func reload() {
        isStale = false
        let now = source()
        isMainLift = Self.isMainLift(exercise, on: now.active?.program, of: programs)
        (history, archivedOn) = Self.read(exercise, storage, programs, now)
        show(index)
    }

    /// Progress's read and the day it was archived; either failing fails the page.
    private static func read(
        _ exercise: Exercise,
        _ storage: any HistoryStorage & ExercisesStorage,
        _ programs: [Program],
        _ now: ProgressModel.Source
    ) -> (Loaded<ProgressHistory>, Day?) {
        let archived = Loaded.reading("Exercise detail", logger: logger) {
            try storage.exercises().archived[exercise.id]
        }
        switch archived {
        case .loaded(let day): return (ProgressModel.read(storage, programs, now), day)
        case .failed(let failure): return (.failed(failure), nil)
        }
    }

    private func show(_ index: Int) {
        self.index = index
        page = history.map {
            ExerciseDetailPage(of: exercise, isMainLift: isMainLift, in: $0, chip: chip, index: index)
        }
    }

    /// Lift type "Automatic" (exercise turn 37a; plan rule 3): the program the app is on decides when it holds the
    /// exercise; else a main lift when any of the app's programs has it as one.
    static func isMainLift(_ exercise: Exercise, on program: Program?, of programs: [Program]) -> Bool {
        if let program, program.sessions.contains(where: { $0.exercises.contains { $0.exercise.id == exercise.id } }) {
            return program.mainLifts.contains { $0.lift.id == exercise.id }
        }
        return programs.contains { $0.mainLifts.contains { $0.lift.id == exercise.id } }
    }
}

/// A page is the screen it was opened as: a path holds the model itself.
extension ExerciseDetailModel: nonisolated Hashable {
    public nonisolated static func == (lhs: ExerciseDetailModel, rhs: ExerciseDetailModel) -> Bool { lhs === rhs }
    public nonisolated func hash(into hasher: inout Hasher) { hasher.combine(ObjectIdentifier(self)) }
}
