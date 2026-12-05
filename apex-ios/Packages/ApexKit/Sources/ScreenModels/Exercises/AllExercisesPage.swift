import Core
import Training

/// All exercises as read: every exercise not archived, with its figures, and how many are archived (plan
/// 2026-12-02-all-exercises). The search and the filter narrow it without a read (`sections(matching:filter:)`).
public struct AllExercisesPage: Hashable, Sendable {
    struct Item: Hashable, Sendable {
        let exercise: Exercise
        let row: ExerciseRow
        let isMainLift: Bool
        let lastDay: Day?
        let archivedOn: Day?
        /// The sets of its last workout, in their order; empty when never done.
        let lastSets: [SetValues]
        /// How many workouts it was done in.
        let timesDone: Int
    }

    /// Every exercise, archived ones included, A–Z.
    private let everything: [Item]
    /// The exercises not archived.
    private var items: [Item] { everything.filter { $0.archivedOn == nil } }
    /// The Archived screen's rows (13a, 14b): every archived exercise A–Z, "Archived Jul 2" under its name and its
    /// best at the right.
    public let archived: [ExerciseRow]
    /// The Archived row's count (16a); nil at 0, when the row is not drawn.
    public var archivedCount: Int? { archived.isEmpty ? nil : archived.count }

    /// The Weight setting it was read with: New exercise's form writes its steps in it.
    let measures: Measures
    /// The day it was read on: Add exercise's rows say how long ago each was done.
    let today: Day

    init(catalog: ExerciseCatalog, figures: ExerciseFigures, measures: Measures, today: Day) {
        self.measures = measures
        self.today = today
        everything = catalog.exercises
            .sorted { ($0.name.lowercased(), $0.id) < ($1.name.lowercased(), $1.id) }
            .map {
                Item(
                    exercise: $0,
                    row: figures.row(of: $0, today: today),
                    isMainLift: catalog.isMainLift($0),
                    lastDay: figures.lastDay(of: $0.id),
                    archivedOn: catalog.archivedOn($0.id),
                    lastSets: figures.lastSets(of: $0.id),
                    timesDone: figures.timesDone($0.id)
                )
            }
        archived = everything.compactMap { item in
            item.archivedOn.map {
                ExerciseRow(
                    id: item.row.id, name: item.row.name, line: $0.archivedLine, best: item.row.best)
            }
        }
    }

    /// The exercise `id`, archived or not.
    func exercise(_ id: Exercise.ID) -> Exercise? { item(id)?.exercise }

    func item(_ id: Exercise.ID) -> Item? { everything.first { $0.exercise.id == id } }

    /// Every exercise, archived ones included, as Swap's Suggested reads them.
    var candidates: [SwapSuggestions.Candidate] {
        everything.map { .init(exercise: $0.exercise, lastDay: $0.lastDay, isArchived: $0.archivedOn != nil) }
    }

    /// New exercise's "Already in your list" for `name` (r10a, r12a, 17a; plan rule 9).
    func matches(for name: String) -> ExerciseMatches {
        ExerciseMatches(name, among: everything.map(\.match))
    }

    /// The exercise named `name`, ignoring case and the spaces around it: ✓ asks before adding a second (r10b, 19a).
    /// One not archived first: with an active twin, the name is already in the list.
    func exact(_ name: String) -> ExerciseMatches.Match? {
        let wanted = name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let named = everything.filter { $0.exercise.name.lowercased() == wanted }
        return (named.first { $0.archivedOn == nil } ?? named.first)?.match
    }

    /// A–Z, a section per first letter (r1b), of the exercises whose name holds `search` (ignoring case) and that
    /// pass `filter`, leaving out `excluded` (the live workout's picker: those already in the workout).
    public func sections(
        matching search: String, filter: ExerciseFilter, excluding excluded: Set<Exercise.ID> = []
    ) -> [ExerciseSection] {
        Self.byLetter(shown(matching: search, filter: filter).filter { !excluded.contains($0.exercise.id) }) {
            $0.exercise.name
        }
        .map { ExerciseSection(letter: $0.letter, rows: $0.rows.map(\.row)) }
    }

    /// The exercises not archived, A–Z, whose name holds `search` (ignoring case) and that pass `filter`.
    func shown(matching search: String, filter: ExerciseFilter) -> [Item] {
        let query = search.trimmingCharacters(in: .whitespaces)
        return items.filter { item in
            (query.isEmpty || item.exercise.name.localizedCaseInsensitiveContains(query))
                && filter.passes(item.exercise, isMainLift: item.isMainLift)
        }
    }

    /// `rows`, in their order, under the first letter of their `name`: `#` for a name that starts with no letter,
    /// last, after Z, as the index draws it.
    static func byLetter<Row>(_ rows: [Row], name: (Row) -> String) -> [(letter: String, rows: [Row])] {
        var sections: [(letter: String, rows: [Row])] = []
        for row in rows {
            let first = name(row).first.map { String($0).uppercased() } ?? "#"
            let letter = first.first?.isLetter == true && first.first?.isASCII == true ? first : "#"
            if sections.last?.letter == letter {
                sections[sections.count - 1].rows.append(row)
            } else {
                sections.append((letter, [row]))
            }
        }
        return sections.filter { $0.letter != "#" } + sections.filter { $0.letter == "#" }
    }

    /// The letter index down the right edge: A to Z, then `#`.
    public static let index =
        (UnicodeScalar("A").value...UnicodeScalar("Z").value).compactMap {
            UnicodeScalar($0).map(String.init)
        } + ["#"]
}

extension AllExercisesPage.Item {
    var match: ExerciseMatches.Match {
        ExerciseMatches.Match(
            id: exercise.id, name: exercise.name, line: row.line, lastDay: lastDay, archivedOn: archivedOn)
    }
}

/// The index jumps when touched and follows a finger dragged down it, as Contacts' does (Ben, 2026-12-03,
/// decisions page card 30).
extension AllExercisesPage {
    /// The index's letter `depth` points down it, its lines `pitch` apart: past either end, that end's letter.
    public static func letter(at depth: Double, pitch: Double) -> String {
        let line = Int((depth / pitch).rounded(.down))
        return index[min(max(line, 0), index.count - 1)]
    }

    /// The section `letter` scrolls to, among those shown (`letters`, in the index's order): its own, else the next
    /// one down the index, else the last. None when nothing is shown.
    public static func section(for letter: String, among letters: [String]) -> String? {
        guard let place = index.firstIndex(of: letter) else { return letters.last }
        return letters.first { (index.firstIndex(of: $0) ?? 0) >= place } ?? letters.last
    }
}
