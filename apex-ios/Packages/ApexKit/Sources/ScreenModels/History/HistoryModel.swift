import Foundation
import OSLog
import Training

/// History (History Demo; history-decisions): every finished workout and every logged run, newest first, grouped by
/// run, narrowed by a quick pill, the search and the filter. A run goes with its day's first workout, or has its own
/// row on a day with none (`CardioFold`). Read whole when it appears and when storage rings (decision 3).
@Observable public final class HistoryModel: Identifiable {
    /// What the list's place holds.
    public enum Content: Equatable {
        case groups([HistoryGroup])
        /// No workout has been finished and no run logged yet.
        case noHistory
        /// Nothing passes the pill, the search and the filter.
        case nothingMatches
        case failed(StorageFailure)
    }

    /// What History lists, newest first, or the failure of its read.
    private var items: Loaded<[HistoryItem]> = .loaded([])
    /// The units the runs are written in, read with the rest.
    private var measures = Measures.standard
    public var pill: QuickPill = .all
    public var query = ""
    public private(set) var filter = HistoryFilter()
    /// The filter sheet is up.
    public var isFiltering = false
    private var open: Set<FilterSection.Group> = [.bodyPart]
    /// Storage changed since the last read. History is read again when it is next shown, never at each write: a
    /// set logged on the Workout tab with History open under Home would otherwise read it all at every tick.
    private var isStale = false

    /// Opens a workout's Session detail. Whoever pushed History sets it.
    var openSession: (UUID) -> Void = { _ in }
    /// Opens a run's detail sheet, then calls back once the last sheet it led to has gone. `ProgramsModel` sets it.
    var openRun: (UUID, _ closed: @escaping () -> Void) -> Void = { _, _ in }

    private let storage: any HistoryStorage & RunLogStorage & UnitsStorage
    /// The app's catalogue as `ProgramsModel` has it at each read, so an exercise edited since this model was made
    /// is named as edited, in a program or not.
    private let catalog: () -> ExerciseCatalog
    private let logger = Logger(subsystem: "com.cadre.apex", category: "ScreenModels")

    public init(
        storage: any HistoryStorage & RunLogStorage & UnitsStorage,
        catalog: @autoclosure @escaping () -> ExerciseCatalog = .unedited
    ) {
        self.storage = storage
        self.catalog = catalog
        read()
    }

    /// Reads it all again.
    public func read() {
        isStale = false
        items = .reading("History", logger: logger) {
            let catalog = catalog()
            return try HistoryItem.items(
                of: HistoryEntry.entries(of: storage.history(), programs: catalog.programs, catalog: catalog),
                runs: storage.loggedRuns())
        }
        measures = storage.readMeasures(logger: logger)
    }

    // periphery:ignore - the Mac tests' way in: History's workouts without its runs (WorkoutHistoryTests)
    /// Every finished workout, newest first, or the failure of the read.
    public var entries: Loaded<[HistoryEntry]> { items.map { $0.compactMap(\.entry) } }

    /// A row's tap: a workout's Session detail, or a run's own row its detail sheet, the Run tab's, over where he is
    /// (plan 2026-12-03-runs-everywhere, task 6). A sheet does not show History again, so what it wrote is read once
    /// it has gone.
    public func open(_ row: HistoryRow) {
        if let id = row.workoutID {
            openSession(id)
        } else if let id = row.runID {
            openRun(id) { [weak self] in self?.appear() }
        }
    }

    /// Storage changed (the bell): read again when next shown.
    public func storageChanged() { isStale = true }

    /// History is shown: read again if storage changed since the last read.
    public func appear() {
        if isStale { read() }
    }

    public var content: Content {
        switch items {
        case .failed(let failure): return .failed(failure)
        case .loaded(let all):
            guard !all.isEmpty else { return .noHistory }
            let shown = all.filter(keeps)
            guard !shown.isEmpty else { return .nothingMatches }
            let narrowed = pill != .all || !searched.isEmpty || !filter.isEmpty
            return .groups(HistoryGroup.groups(of: shown, all: all, counted: !narrowed, measures: measures))
        }
    }

    /// "Show 12 sessions": how many rows the list holds with the picks made, run rows too (the demo's `nSess`).
    public var showLabel: String {
        let count = loadedItems.filter(keeps).count
        return count == 1 ? "Show 1 session" : "Show \(count) sessions"
    }

    /// "Reset (2)", "Reset".
    public var resetLabel: String { filter.isEmpty ? "Reset" : "Reset (\(filter.count))" }

    /// The filter sheet's groups, each offering what History holds: the six body parts, the kinds of session and
    /// the programs done, and every exercise logged, A to Z.
    public var sections: [FilterSection] {
        let all = loaded
        let kinds = Set(all.compactMap(\.session.kind))
        let programIDs = Set(all.compactMap(\.ofRun?.program.id))
        let exercises = Dictionary(all.flatMap(\.trained).map { ($0.id, $0) }) { first, _ in first }.values
            .sorted { $0.name < $1.name }
        typealias Option = FilterSection.Option
        return [
            section(
                .bodyPart,
                BodyPart.allCases.map {
                    Option(id: $0.rawValue, name: $0.name, isPicked: filter.bodyParts.contains($0))
                }),
            section(
                .session,
                SessionKind.allCases.filter(kinds.contains).map {
                    Option(id: $0.name, name: $0.name, isPicked: filter.kinds.contains($0))
                }),
            section(
                .program,
                catalog().programs.filter { programIDs.contains($0.id) }.map {
                    Option(id: $0.id, name: $0.name, isPicked: filter.programs.contains($0.id))
                }),
            section(
                .exercise,
                exercises.map {
                    Option(id: $0.id, name: $0.name, isPicked: filter.exercises.contains($0.id))
                }),
        ]
    }

    /// Opens a group of the sheet, or closes it.
    public func toggle(_ group: FilterSection.Group) {
        if open.remove(group) == nil { open.insert(group) }
    }

    /// Picks an option of a group, or takes the pick back. The list behind follows at once.
    public func toggle(_ option: FilterSection.Option.ID, in group: FilterSection.Group) {
        switch group {
        case .bodyPart:
            if let part = BodyPart(rawValue: option) { filter.bodyParts.formSymmetricDifference([part]) }
        case .session:
            if let kind = SessionKind.allCases.first(where: { $0.name == option }) {
                filter.kinds.formSymmetricDifference([kind])
            }
        case .program: filter.programs.formSymmetricDifference([option])
        case .exercise: filter.exercises.formSymmetricDifference([option])
        }
    }

    public func reset() { filter = HistoryFilter() }

    private var loadedItems: [HistoryItem] {
        if case .loaded(let all) = items { all } else { [] }
    }

    private var loaded: [HistoryEntry] { loadedItems.compactMap(\.entry) }

    private var searched: String { query.trimmingCharacters(in: .whitespacesAndNewlines) }

    /// Whether `item` passes the pill, the search (a workout's session name or an exercise logged in it, a run
    /// row's title "Run", ignoring case; the export leaves what it matches open: NEEDS BEN 4) and the filter.
    private func keeps(_ item: HistoryItem) -> Bool {
        let words = searched
        let names =
            switch item {
            case .workout(let entry, _): [entry.session.name] + entry.trained.map(\.name)
            case .run: [CardioLine.runKind]
            }
        let found = words.isEmpty || names.contains { $0.localizedCaseInsensitiveContains(words) }
        return found && pill.keeps(item) && filter.keeps(item)
    }

    private func section(_ group: FilterSection.Group, _ options: [FilterSection.Option]) -> FilterSection {
        FilterSection(group, options: options, isOpen: open.contains(group))
    }
}

extension HistoryModel: nonisolated Hashable {
    public nonisolated static func == (lhs: HistoryModel, rhs: HistoryModel) -> Bool { lhs === rhs }
    public nonisolated func hash(into hasher: inout Hasher) { hasher.combine(ObjectIdentifier(self)) }
}
