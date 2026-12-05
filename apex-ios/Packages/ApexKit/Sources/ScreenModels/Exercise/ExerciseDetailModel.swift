import Core
import Foundation
import OSLog
import Observation
import Training

/// Exercise detail's model: one read, History's and the run as Home has it (Progress's), and the period the chip
/// and the arrows pick (plan 2026-12-02-exercise-detail). It stores nothing and changes nothing; the bell marks it
/// stale and it reads again when next shown, as Progress does.
@Observable public final class ExerciseDetailModel: Identifiable {
    /// The exercise's name as Ben last saved it: the page's title, whatever its read did.
    public var title: String { exercise.name }
    /// "Legs · Barbell": the body parts it trains and its equipment, the line under the large title (APEX README,
    /// "Editing an exercise": "Quads · Glutes · Barbell", which names muscles where the app names body parts).
    public var subheader: String {
        let parts = BodyPart.allCases.filter(exercise.bodyParts.contains).map(\.name)
        return (parts + [exercise.equipment?.name].compactMap(\.self)).joined(separator: " · ")
    }
    /// The Note card's text (no note, no card).
    public var note: String? { exercise.note }
    /// Resources' links, in the order they were added, read with the page.
    public internal(set) var links: [ExerciseLink] = []
    /// The one-time line under Resources: while there is a link and its menu has never been used (turn 30a).
    public var showsLinkHint: Bool {
        get { !links.isEmpty && !linkHintSeen }
        set { linkHintSeen = !newValue }
    }
    /// Read with the page.
    private var linkHintSeen = true
    /// What Add link's sheet holds so far, while it is open; nil while it is closed. Its address is fetched once it
    /// stops changing (`ExerciseDetailModel+LinkPreviews.swift`), as Edit link's is.
    public var linkBeingAdded: String? { didSet { sheetAddressChanged(linkBeingAdded) } }
    /// Edit link's sheet, while it is up.
    public var linkBeingEdited: LinkDraft? { didSet { sheetAddressChanged(linkBeingEdited?.address) } }
    /// The title typed in Add link's sheet; nil while he has typed none, and the sheet shows the page's.
    var titleBeingAdded: String?
    /// The preview of the open sheet's address: fetching, fetched, or (Edit link's, as it opens) the link's own.
    public internal(set) var sheetPreview: SheetPreview?
    /// The links kept by ✓ while their fetch was still out: their rows show the spinner until it lands.
    public internal(set) var fetchingLinks: Set<UUID> = []
    /// The fetch of the open sheet's address, or the address Edit link opened with (nothing to fetch).
    var sheetFetch: SheetFetch?
    /// The link Remove took, while its Undo is offered.
    public internal(set) var removedLink: ExerciseLink?
    /// Set est. 1RM's sheet, while it is open.
    public var settingMax: SetMaxModel?
    /// Edit exercise's sheet, while it is open.
    public var editing: EditExerciseModel?
    /// The page, or the failure of the read it comes from: never an empty page.
    public private(set) var page: Loaded<ExerciseDetailPage>
    /// 6M is the chip first shown, as Progress's.
    public private(set) var chip = ProgressChip.sixMonths
    /// What the period's label and card slide in on, and from which side, as Progress's (motion 23a).
    public private(set) var turns = PeriodTurns()
    /// "What is est. 1RM?" open in place (turn 8a).
    public var explanationOpen = false
    /// Whoever pushed the page opens a workout's Session detail, at this exercise.
    package var openSession: (UUID, Exercise.ID) -> Void = { _, _ in }
    /// The Rep records page's History, narrowed to one count by its menu; nil is All reps.
    public var recordsReps: Int?
    /// The day it was archived, read with the page; nil while it is in the lists.
    public private(set) var archivedOn: Day?
    /// Archive's question is open (the demo's sheet: its line, Archive <name>, Cancel).
    public var isAskingToArchive = false
    /// A write that failed (Archive, Unarchive, a link), while it is said.
    public var writeFailure: StorageFailure?
    /// The alert's title for a write that failed: the page's, and Add link's sheet's while it is up.
    public static let writeFailureTitle = "Could not change the exercise"
    /// Whoever pushed the page pushes it, or its Rep records or Sessions page over it (nil is the page itself).
    private var push: (ExerciseDetailModel, Subpage?) -> Void = { _, _ in }

    /// A page of the exercise's own, behind a card's Show all (exercise turn 9: never expanded in place).
    public nonisolated enum Subpage: Hashable, Sendable {
        case records, sessions
    }

    /// The exercise as the last read found it: Ben's edit of a built-in is laid over the program's there.
    private(set) var exercise: Exercise
    let storage: any HistoryStorage & ExercisesStorage & UnitsStorage
    /// The gateway to the links' previews (`LinkPreviews`), and the half second after typing stops.
    let previews: any LinkPreviews
    let previewWait: @Sendable (Duration) async throws -> Void
    /// The app's programs as written: each read lays the edits over them (`ExerciseCatalog`).
    private let definitions: [Program]
    let source: () -> ProgressModel.Source
    /// The catalog the last read made; nil when it failed.
    private(set) var catalog: ExerciseCatalog?
    private var history: Loaded<ProgressHistory>
    private(set) var isMainLift: Bool
    /// Ben's stated est. 1RM, read with the page.
    private(set) var stated: StatedMax?
    /// Which of the chip's pages, 0 the latest.
    private var index = 0
    private var isStale = false
    static let logger = Logger(subsystem: "com.cadre.apex", category: "ScreenModels")

    init(
        exercise: Exercise,
        storage: any HistoryStorage & ExercisesStorage & UnitsStorage,
        programs: [Program],
        previews: any LinkPreviews,
        previewWait: @escaping @Sendable (Duration) async throws -> Void,
        source: @escaping () -> ProgressModel.Source
    ) {
        self.storage = storage
        self.previews = previews
        self.previewWait = previewWait
        definitions = programs
        self.source = source
        let read = Self.read(exercise, storage, programs, source())
        self.exercise = read.exercise
        isMainLift = read.isMainLift
        history = read.history
        archivedOn = read.archivedOn
        links = read.links
        catalog = read.catalog
        linkHintSeen = read.linkHintSeen
        stated = read.stated
        page = read.history.map {
            ExerciseDetailPage(
                of: read.exercise, isMainLift: read.isMainLift, stated: read.stated, in: $0, chip: .sixMonths, index: 0)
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
        openingSessions openSession: @escaping (UUID, Exercise.ID) -> Void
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
    public func open(_ session: ExerciseSession) { openSession(session.workoutID, exercise.id) }

    /// A rep record: the workout that set it.
    public func open(_ record: RepRecords.Record) { openSession(record.workoutID, exercise.id) }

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
    func write(_ title: String, _ write: () throws -> Void) {
        writeFailure = .writing(title, logger: Self.logger, write)
        if writeFailure == nil { reload() }
    }

    func reload() {
        isStale = false
        let read = Self.read(exercise, storage, definitions, source())
        exercise = read.exercise
        isMainLift = read.isMainLift
        history = read.history
        archivedOn = read.archivedOn
        links = read.links
        catalog = read.catalog
        linkHintSeen = read.linkHintSeen
        stated = read.stated
        show(index)
    }

    /// What one read of the page finds.
    private struct Read {
        var exercise: Exercise
        var isMainLift = false
        var history: Loaded<ProgressHistory>
        var archivedOn: Day?
        var links: [ExerciseLink] = []
        var catalog: ExerciseCatalog?
        var linkHintSeen = true
        var stated: StatedMax?
    }

    /// The catalog (the exercise as Ben edited it, the day it was archived), its links and Progress's read over the
    /// edited programs; any of them failing fails the page.
    private static func read(
        _ exercise: Exercise,
        _ storage: any HistoryStorage & ExercisesStorage & UnitsStorage,
        _ definitions: [Program],
        _ now: ProgressModel.Source
    ) -> Read {
        let stored = Loaded.reading("Exercise detail", logger: logger) {
            (
                try storage.exercises(), try storage.links(of: exercise.id), try storage.hasSeenLinkHint(),
                try storage.statedMax(of: exercise.id)
            )
        }
        let exercises: StoredExercises
        let links: [ExerciseLink]
        let linkHintSeen: Bool
        let stated: StatedMax?
        switch stored {
        case .loaded(let read): (exercises, links, linkHintSeen, stated) = read
        case .failed(let failure): return Read(exercise: exercise, history: .failed(failure))
        }
        let catalog = ExerciseCatalog(programs: definitions, stored: exercises)
        let current = catalog.exercise(exercise.id) ?? exercise
        return Read(
            exercise: current,
            isMainLift: catalog.isMainLift(current, on: now.active?.program),
            history: ProgressModel.read(storage, catalog.programs, now),
            archivedOn: catalog.archivedOn(exercise.id),
            links: links,
            catalog: catalog,
            linkHintSeen: linkHintSeen,
            stated: stated
        )
    }

    /// Today's page of 6M: what Set est. 1RM says, whatever page is on screen. Nil while the read failed.
    func todaysPage() -> ExerciseDetailPage? {
        guard case .loaded(let history) = history else { return nil }
        return ExerciseDetailPage(
            of: exercise, isMainLift: isMainLift, stated: stated, in: history, chip: .sixMonths, index: 0)
    }

    private func show(_ index: Int) {
        self.index = index
        page = history.map {
            ExerciseDetailPage(of: exercise, isMainLift: isMainLift, stated: stated, in: $0, chip: chip, index: index)
        }
    }
}

/// A page is the screen it was opened as: a path holds the model itself.
extension ExerciseDetailModel: nonisolated Hashable {
    public nonisolated static func == (lhs: ExerciseDetailModel, rhs: ExerciseDetailModel) -> Bool { lhs === rhs }
    public nonisolated func hash(into hasher: inout Hasher) { hasher.combine(ObjectIdentifier(self)) }
}
