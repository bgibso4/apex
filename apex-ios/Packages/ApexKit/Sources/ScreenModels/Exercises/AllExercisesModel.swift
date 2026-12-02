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

    private let storage: any HistoryStorage & ExercisesStorage
    private let programs: [Program]
    private let today: () -> Day
    private var isStale = false
    private static let logger = Logger(subsystem: "com.cadre.apex", category: "ScreenModels")

    init(storage: any HistoryStorage & ExercisesStorage, programs: [Program], today: @escaping () -> Day) {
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

    /// Storage changed (the bell): read again when next shown.
    public func storageChanged() { isStale = true }

    /// Shown again: read if storage changed since.
    public func appear() {
        guard isStale else { return }
        isStale = false
        page = Self.read(storage, programs, today())
    }

    private static func read(
        _ storage: any HistoryStorage & ExercisesStorage, _ programs: [Program], _ today: Day
    ) -> Loaded<AllExercisesPage> {
        .reading("All exercises", logger: logger) {
            let catalog = ExerciseCatalog(programs: programs, stored: try storage.exercises())
            let entries = try HistoryEntry.entries(of: try storage.history(), programs: programs)
            return AllExercisesPage(catalog: catalog, figures: ExerciseFigures(entries), today: today)
        }
    }
}

extension AllExercisesModel: nonisolated Hashable {
    public nonisolated static func == (lhs: AllExercisesModel, rhs: AllExercisesModel) -> Bool { lhs === rhs }
    public nonisolated func hash(into hasher: inout Hasher) { hasher.combine(ObjectIdentifier(self)) }
}
