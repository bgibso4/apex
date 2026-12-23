import Core
import Training

/// Add exercise's list (APEX README, "Workout session, Add exercise"; the live demo's `aRow` and `aHead`): every
/// exercise in every order, narrowed by the filter and the search alone. Swap's list under Suggested is the same,
/// A to Z, without what the workout holds (Ben, 2026-12-05: "Flat rows"; 2026-12-07: "alphabetical like we were").
/// Recent, newest first, never done after, those already in today's workout last; A to Z, a label per letter; Most
/// done, the most workouts first.
extension ExercisePicker {
    /// The list's one order at a time, picked on the Filter page (`SORTS`).
    public enum Order: String, CaseIterable, Hashable, Sendable {
        case recent = "Recent"
        case aToZ = "A to Z"
        case mostDone = "Most done"
    }

    /// A row: the name, under it the equipment and when it was last done, and at the right its last sets.
    public struct Row: Identifiable, Hashable, Sendable {
        public let id: Exercise.ID
        public let name: String
        /// "Barbell · 2 weeks ago"; picked, what Add gives it: "3 sets of 8 at 135 lb, from last time".
        public let line: String
        /// "3 × 135 lb × 8", "Never done", "Already in today’s workout"; nil while picked, when the dot is drawn.
        public let history: String?
        /// Already in today's workout: drawn dimmed, and a tap picks nothing (the lead's default, issue 316).
        public let isInWorkout: Bool
        public let isPicked: Bool
        /// Just made from the picker's New exercise: the "New" tag.
        public let isNew: Bool
    }

    /// Recent's and Most done's one label ("All exercises", "All chest") with the order as its note, or A to Z's
    /// letter. Its rows are empty when nothing passes (`emptyLine`).
    public struct Section: Identifiable, Hashable, Sendable {
        public let label: String
        public let note: String?
        public let rows: [Row]
        public var id: String { label }
    }

    /// The live picker's list, Add exercise's and Swap's, in `order`. The exercise New exercise came back with is
    /// listed whatever the filter while the search holds it, and first: in A to Z, under its letter. Swap never lists
    /// it while the workout holds it, as it lists nothing the workout holds.
    public var list: [Section] {
        // Swap leaves out what the workout holds; Add exercise only what was swapped out today.
        let leftOut = purpose == .add ? swappedOut : excluded
        var items = page.shown(matching: search, filter: filter).filter { !leftOut.contains($0.exercise.id) }
        if let brought, !items.contains(where: { $0.exercise.id == brought }),
            purpose == .add || !leftOut.contains(brought),
            let item = page.shown(matching: search, filter: ExerciseFilter()).first(where: { $0.exercise.id == brought }
            )
        {
            items.append(item)
        }
        let label = filter.bodyPart.map { "All \($0.name.lowercased())" } ?? "All exercises"
        guard !items.isEmpty else { return [Section(label: label, note: order.rawValue, rows: [])] }
        switch order {
        case .aToZ:
            return AllExercisesPage.byLetter(items) { $0.exercise.name }.map {
                Section(label: $0.letter, note: nil, rows: $0.rows.map(row))
            }
        case .recent:
            let rank = { (item: AllExercisesPage.Item) -> (Int, Int) in
                if item.exercise.id == brought { return (-1, 0) }
                if excluded.contains(item.exercise.id) { return (2, 0) }
                guard let day = item.lastDay else { return (1, 0) }
                return (0, page.today.days(since: day))
            }
            return [Section(label: label, note: order.rawValue, rows: sorted(items, by: rank).map(row))]
        case .mostDone:
            let rows = sorted(items) { ($0.exercise.id == brought ? 0 : 1, -$0.timesDone) }.map(row)
            return [Section(label: label, note: order.rawValue, rows: rows)]
        }
    }

    /// `items` by `rank`, then A–Z.
    private func sorted(
        _ items: [AllExercisesPage.Item], by rank: (AllExercisesPage.Item) -> (Int, Int)
    ) -> [AllExercisesPage.Item] {
        items.enumerated()
            .sorted {
                let (first, second) = (rank($0.element), rank($1.element))
                return (first.0, first.1, $0.offset) < (second.0, second.1, $1.offset)
            }
            .map(\.element)
    }

    private func row(_ item: AllExercisesPage.Item) -> Row {
        let isInWorkout = excluded.contains(item.exercise.id)
        let isPicked = picked == item.exercise.id
        // Its equipment, where it has one, and how long ago, but for one already in today's workout.
        let ago = isInWorkout ? nil : item.lastDay.map { Self.ago(page.today.days(since: $0)) }
        let line =
            isPicked
            ? pickedLine(item.lastSets, of: item.exercise)
            : [item.exercise.equipment?.name, ago].compactMap(\.self).joined(separator: " · ")
        let history: String? =
            if isPicked {
                nil
            } else if isInWorkout {
                "Already in today’s workout"
            } else if let first = item.lastSets.first {
                ([String(item.lastSets.count)] + [weight(first), amount(first)].compactMap(\.self))
                    .joined(separator: " × ")
            } else {
                "Never done"
            }
        return Row(
            id: item.exercise.id,
            name: item.exercise.name,
            line: line,
            history: history,
            isInWorkout: isInWorkout,
            isPicked: isPicked,
            isNew: broughtIsNew && item.exercise.id == brought
        )
    }

    /// What Add gives the exercise, as `WorkoutChange.Plan(last:)` plans it: its last time's sets, from the first.
    /// A load added to the body is signed (`Measures.load`), as the demo writes its picked Chest Dip: "3 sets of 8 at
    /// +25 lb, from last time". Weighted Pull-up and Dips are (issue 375, B1).
    private func pickedLine(_ sets: [SetValues], of exercise: Exercise) -> String {
        guard let first = sets.first else { return "Never done, you fill in the first set" }
        let weight = first.pounds.map { page.measures.loadWithUnit($0, typed: first.kilograms, as: exercise.weight) }
        let what = [amount(first), weight.map { "at \($0)" }].compactMap(\.self)
        return "\(sets.count) sets of \(what.joined(separator: " ")), from last time"
    }

    /// A set's weight in the Weight setting, with its unit, as typed: "135 lb"; nil for none.
    func weight(_ set: SetValues) -> String? {
        set.pounds.map { page.measures.weightWithUnit($0, typed: set.kilograms) }
    }

    /// What the list says when nothing passes: the demo's words for a filter; for a search alone, the search's.
    public var emptyLine: String {
        filter.isOn ? "No exercises match this filter." : "No exercises match this search."
    }

    /// A set's reps, time or distance, as `WorkoutChange.Plan(last:)` reads its kind: the time first, the meters
    /// of a set with no reps, else the reps.
    func amount(_ set: SetValues) -> String? {
        if let seconds = set.seconds { return LiveWorkoutModel.clock(Double(seconds)) }
        if let meters = set.meters, set.reps == nil { return "\(meters) m" }
        return set.reps.map(String.init)
    }

    /// How long ago, as the demo writes it (`ago`): "today", "yesterday", "3 days ago", "last week", "2 weeks ago",
    /// "over a month ago".
    package static func ago(_ days: Int) -> String {
        switch days {
        case ...0: "today"
        case 1: "yesterday"
        case 2..<7: "\(days) days ago"
        case 7..<14: "last week"
        case 14..<31: "\(Int((Double(days) / 7).rounded())) weeks ago"
        default: "over a month ago"
        }
    }
}
