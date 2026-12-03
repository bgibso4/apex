import Foundation
import OSLog
import Training

/// History (History Demo; history-decisions): every finished workout, newest first, grouped by run, narrowed by a
/// quick pill, the search and the filter. Read whole when it appears and when storage rings (decision 3).
@Observable public final class HistoryModel: Identifiable {
    /// What the list's place holds.
    public enum Content: Equatable {
        case groups([HistoryGroup])
        /// No workout has been finished yet.
        case noHistory
        /// Nothing passes the pill, the search and the filter.
        case nothingMatches
        case failed(StorageFailure)
    }

    public private(set) var entries: Loaded<[HistoryEntry]> = .loaded([])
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

    private let storage: HistoryStorage
    /// The app's programs as `ProgramsModel` has them at each read, so an exercise edited since this model was
    /// made is named as edited (`ExerciseCatalog`).
    private let programs: () -> [Program]
    private let logger = Logger(subsystem: "com.cadre.apex", category: "ScreenModels")

    public init(storage: HistoryStorage, programs: @autoclosure @escaping () -> [Program] = Program.builtIn) {
        self.storage = storage
        self.programs = programs
        read()
    }

    /// Reads it all again.
    public func read() {
        isStale = false
        entries = .reading("History", logger: logger) {
            try HistoryEntry.entries(of: storage.history(), programs: programs())
        }
    }

    /// A row's tap: its Session detail.
    public func open(_ row: HistoryRow) {
        if let id = row.workoutID { openSession(id) }
    }

    /// Storage changed (the bell): read again when next shown.
    public func storageChanged() { isStale = true }

    /// History is shown: read again if storage changed since the last read.
    public func appear() {
        if isStale { read() }
    }

    public var content: Content {
        switch entries {
        case .failed(let failure): return .failed(failure)
        case .loaded(let all):
            guard !all.isEmpty else { return .noHistory }
            let shown = all.filter(keeps)
            guard !shown.isEmpty else { return .nothingMatches }
            let narrowed = pill != .all || !searched.isEmpty || !filter.isEmpty
            return .groups(HistoryGroup.groups(of: shown, all: all, counted: !narrowed))
        }
    }

    /// "Show 12 sessions": how many the list holds with the picks made.
    public var showLabel: String {
        let count = loaded.filter(keeps).count
        return count == 1 ? "Show 1 session" : "Show \(count) sessions"
    }

    /// "Reset (2)", "Reset".
    public var resetLabel: String { filter.isEmpty ? "Reset" : "Reset (\(filter.count))" }

    /// The filter sheet's groups, each offering what History holds: the six body parts, the kinds of session and
    /// the programs done, and every exercise logged, A to Z.
    public var sections: [FilterSection] {
        let all = loaded
        let kinds = Set(all.compactMap(\.session.kind))
        let programIDs = Set(all.map(\.program.id))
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
                programs().filter { programIDs.contains($0.id) }.map {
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

    private var loaded: [HistoryEntry] {
        if case .loaded(let all) = entries { all } else { [] }
    }

    private var searched: String { query.trimmingCharacters(in: .whitespacesAndNewlines) }

    /// Whether `entry` passes the pill, the search (its session's name or an exercise logged in it, ignoring case;
    /// the export leaves what it matches open) and the filter.
    private func keeps(_ entry: HistoryEntry) -> Bool {
        let words = searched
        let found =
            words.isEmpty
            || ([entry.session.name] + entry.trained.map(\.name)).contains {
                $0.localizedCaseInsensitiveContains(words)
            }
        return found && pill.keeps(entry) && filter.keeps(entry)
    }

    private func section(_ group: FilterSection.Group, _ options: [FilterSection.Option]) -> FilterSection {
        FilterSection(group, options: options, isOpen: open.contains(group))
    }
}

extension HistoryModel: nonisolated Hashable {
    public nonisolated static func == (lhs: HistoryModel, rhs: HistoryModel) -> Bool { lhs === rhs }
    public nonisolated func hash(into hasher: inout Hasher) { hasher.combine(ObjectIdentifier(self)) }
}
