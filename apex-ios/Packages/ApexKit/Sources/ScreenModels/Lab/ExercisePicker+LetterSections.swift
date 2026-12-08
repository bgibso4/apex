#if DEBUG
    /// Swap's list as the lab's Cards draws it (`SwapListStyle.cards`): All exercises' rows A to Z under their
    /// letters, narrowed by the search, without what the workout holds, as Swap listed them before #396.
    extension ExercisePicker {
        public var letterSections: [ExerciseSection] {
            page.sections(matching: search, filter: ExerciseFilter()).compactMap { section in
                let rows = section.rows.filter { !excluded.contains($0.id) }
                return rows.isEmpty ? nil : ExerciseSection(letter: section.letter, rows: rows)
            }
        }
    }
#endif
