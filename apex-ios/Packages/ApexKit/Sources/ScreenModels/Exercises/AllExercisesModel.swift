import Core
import OSLog
import Observation
import Training

/// All exercises' model (plan 2026-12-02-all-exercises): one read of the exercises and of History, and the search
/// and the filter over it. Pushed from Progress's All exercises card.
@Observable public final class AllExercisesModel {
    /// The page, or the failure of the read: never an empty list in its place.
    public private(set) var page: Loaded<AllExercisesPage>
    /// What the search field holds.
    public var search = ""
    /// The filter applied (✓ on the sheet).
    public var filter = ExerciseFilter()
    /// The filter's sheet is open.
    public var isFiltering = false
    /// New exercise, while its sheet is open.
    public var newExercise: NewExerciseModel?
    /// Opens an exercise's Exercise detail, given by whoever pushed the screen (Progress).
    var opens: ((Exercise) -> Void)?
    /// Pushes the Archived screen, given by whoever pushed this one.
    var opensArchived: (() -> Void)?
    /// A write the Archived screen asked for that failed, while it is said.
    public var writeFailure: StorageFailure?

    private let storage: any HistoryStorage & ExercisesStorage & UnitsStorage
    private let programs: [Program]
    private let today: () -> Day
    private var isStale = false
    private static let logger = Logger(subsystem: "com.cadre.apex", category: "ScreenModels")

    init(storage: any HistoryStorage & ExercisesStorage & UnitsStorage, programs: [Program], today: @escaping () -> Day)
    {
        self.storage = storage
        self.programs = programs
        self.today = today
        page = Self.read(storage, programs, today())
    }

    /// The sections the search and the filter leave.
    public var sections: [ExerciseSection] {
        guard case .loaded(let page) = page else { return [] }
        return page.sections(matching: search, filter: filter)
    }

    /// The Archived screen's rows, A–Z.
    public var archived: [ExerciseRow] {
        guard case .loaded(let page) = page else { return [] }
        return page.archived
    }

    /// A row, of the list or of the Archived screen: its Exercise detail (turn 13: an archived one's too).
    public func open(_ id: Exercise.ID) {
        guard case .loaded(let page) = page, let exercise = page.exercise(id) else { return }
        opens?(exercise)
    }

    /// The Archived row at the list's foot (16a).
    public func openArchived() { opensArchived?() }

    /// The floating +: New exercise, empty.
    public func openNewExercise() {
        guard case .loaded(let page) = page else { return }
        newExercise = NewExerciseModel(
            page: page,
            storage: storage,
            finish: { [weak self] _ in
                self?.newExercise = nil
                self?.reload()
            },
            open: { [weak self] in self?.open($0) }
        )
    }

    /// The Archived screen's swipe (13b, 15b): back in the list, with its history.
    public func unarchive(_ id: Exercise.ID) {
        writeFailure = .writing("Unarchive exercise", logger: Self.logger) { try storage.unarchive(id) }
        if writeFailure == nil { reload() }
    }

    /// Storage changed (the bell): read again when next shown.
    public func storageChanged() { isStale = true }

    /// Shown again: read if storage changed since.
    public func appear() {
        guard isStale else { return }
        reload()
    }

    /// Reads again now: after its own writes, which a shown page does not wait to be shown again for.
    private func reload() {
        isStale = false
        page = Self.read(storage, programs, today())
    }

    private static func read(
        _ storage: any HistoryStorage & ExercisesStorage & UnitsStorage, _ programs: [Program], _ today: Day
    ) -> Loaded<AllExercisesPage> {
        .reading("All exercises", logger: logger) { try page(storage, programs, today) }
    }

    /// The page as read: All exercises', and the live workout's picker (Swap, Add exercise).
    static func page(
        _ storage: any HistoryStorage & ExercisesStorage & UnitsStorage, _ programs: [Program], _ today: Day
    ) throws -> AllExercisesPage {
        let catalog = ExerciseCatalog(programs: programs, stored: try storage.exercises())
        let entries = try HistoryEntry.entries(of: try storage.history(), programs: programs)
        let measures = Measures(try storage.units())
        let figures = ExerciseFigures(entries, measures: measures)
        return AllExercisesPage(catalog: catalog, figures: figures, measures: measures, today: today)
    }
}

extension AllExercisesModel: nonisolated Hashable {
    public nonisolated static func == (lhs: AllExercisesModel, rhs: AllExercisesModel) -> Bool { lhs === rhs }
    public nonisolated func hash(into hasher: inout Hasher) { hasher.combine(ObjectIdentifier(self)) }
}
