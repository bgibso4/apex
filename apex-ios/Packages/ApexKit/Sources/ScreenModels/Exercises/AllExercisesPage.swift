import Core
import Training

/// All exercises as read: every exercise not archived, with its figures, and how many are archived (plan
/// 2026-12-02-all-exercises). The search and the filter narrow it without a read (`sections(matching:filter:)`).
public struct AllExercisesPage: Hashable, Sendable {
    struct Item: Hashable, Sendable {
        let exercise: Exercise
        let row: ExerciseRow
        let isMainLift: Bool
    }

    private let items: [Item]
    /// The Archived row's count (16a); nil at 0, when the row is not drawn.
    public let archivedCount: Int?

    init(catalog: ExerciseCatalog, figures: ExerciseFigures, today: Day) {
        items = catalog.active
            .sorted { ($0.name.lowercased(), $0.id) < ($1.name.lowercased(), $1.id) }
            .map { Item(exercise: $0, row: figures.row(of: $0, today: today), isMainLift: catalog.isMainLift($0)) }
        let archived = catalog.exercises.count - catalog.active.count
        archivedCount = archived > 0 ? archived : nil
    }

    /// A–Z, a section per first letter (r1b), of the exercises whose name holds `search` (ignoring case) and that
    /// pass `filter`.
    public func sections(matching search: String, filter: ExerciseFilter) -> [ExerciseSection] {
        let query = search.trimmingCharacters(in: .whitespaces)
        let shown = items.filter { item in
            (query.isEmpty || item.exercise.name.localizedCaseInsensitiveContains(query))
                && filter.passes(item.exercise, isMainLift: item.isMainLift)
        }
        var sections: [ExerciseSection] = []
        for item in shown {
            let first = item.exercise.name.first.map { String($0).uppercased() } ?? "#"
            let letter = first.first?.isLetter == true && first.first?.isASCII == true ? first : "#"
            if sections.last?.letter == letter {
                let last = sections.removeLast()
                sections.append(ExerciseSection(letter: letter, rows: last.rows + [item.row]))
            } else {
                sections.append(ExerciseSection(letter: letter, rows: [item.row]))
            }
        }
        // `#` goes last, after Z, as the index draws it.
        return sections.filter { $0.letter != "#" } + sections.filter { $0.letter == "#" }
    }

    /// The letter index down the right edge: A to Z, then `#`.
    public static let index =
        (UnicodeScalar("A").value...UnicodeScalar("Z").value).compactMap {
            UnicodeScalar($0).map(String.init)
        } + ["#"]
}
