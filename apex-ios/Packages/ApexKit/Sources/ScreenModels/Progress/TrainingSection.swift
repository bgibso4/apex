/// Progress's Training: its four tiles and the note at the right of its header ("27 weeks", "week 3 of 12",
/// "53 weeks · by month").
public nonisolated struct TrainingSection: Equatable, Sendable {
    public let note: String
    public let tiles: [TrainingTile]

    init(on chip: ProgressChip, over period: ProgressPeriod, in history: ProgressHistory) {
        let bucket = ProgressBucket.of(chip, over: period.days)
        let weeks: [TrainingWeek]
        if chip == .program {
            weeks = period.run.map { TrainingWeek.ofProgram($0, in: history) } ?? []
            let isOn = period.run?.endedOn == nil
            note = (isOn ? period.run?.progress.weekOfProgram?.lowercased() : nil) ?? "\(weeks.count) weeks"
        } else {
            weeks = TrainingWeek.calendar(over: period.days, in: history)
            note = "\(weeks.count) weeks" + (bucket.note.map { " · \($0)" } ?? "")
        }
        tiles = TrainingTile.tiles(
            slots: TrainingWeek.slots(of: weeks, by: bucket),
            average: TrainingWeek.average(of: weeks),
            week: weeks.first { $0.kind == .underWay } ?? weeks.last { $0.kind != .ahead },
            planned: history.program?.sessions.count
        )
    }
}
