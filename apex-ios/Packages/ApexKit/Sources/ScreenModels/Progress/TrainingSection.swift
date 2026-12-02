/// Progress's Training: its four tiles and the note at the right of its header ("27 weeks", "week 3 of 12",
/// "53 weeks · by month").
public nonisolated struct TrainingSection: Equatable, Sendable {
    /// Nil on a page with no program.
    public let note: String?
    public let tiles: [TrainingTile]

    init(on chip: ProgressChip, over period: ProgressPeriod, in history: ProgressHistory) {
        let bucket = ProgressBucket.of(chip, over: period.days)
        let weeks: [TrainingWeek]
        if chip == .program {
            weeks = period.run.map { TrainingWeek.ofProgram($0, in: history) } ?? []
            let run = period.run
            note = run.map { ($0.endedOn == nil ? $0.progress.weekOfProgram : nil) ?? Self.counted(weeks.count) }
        } else {
            weeks = TrainingWeek.calendar(over: period.days, in: history)
            note = Self.counted(weeks.count) + (bucket.note.map { " · \($0)" } ?? "")
        }
        tiles = TrainingTile.tiles(
            slots: TrainingWeek.slots(of: weeks, by: bucket),
            average: TrainingWeek.average(of: weeks),
            week: weeks.first { $0.kind == .underWay } ?? weeks.last { $0.kind != .ahead },
            // A program's page says its own program's sessions a week; the others, the program the app is on.
            planned: (period.run?.progress.program ?? history.program)?.sessions.count
        )
    }

    private static func counted(_ weeks: Int) -> String { weeks == 1 ? "1 week" : "\(weeks) weeks" }
}
