import Core
import Training

extension HistoryFixture.Writer {
    /// Starts a run of `id`, one of `programs`, on `first` and does each of its sessions on its day through
    /// `end`, but on the days `missed`; on `twoADay`, Monday's session that morning and the day's own that evening.
    mutating func run(
        of id: Program.ID,
        in programs: [Program],
        from first: Day,
        through end: Day,
        missed: Set<Day>,
        twoADay: Day? = nil
    ) throws {
        guard let program = programs.first(where: { $0.id == id }) else { fatalError("No sample \(id)") }
        try store.startRun(of: id, on: first)
        var day = first
        while day <= end {
            let week = day.days(since: first) / 7 + 1
            if day == twoADay, let squat = program.sessions(on: .monday).first {
                // Monday's session, done the next morning, then the day's own in the evening (9b).
                let monday = day.adding(days: -1).iso
                try done(squat, week: week, of: program, on: day, at: 6 * 60 + 10, records: monday)
                for session in program.sessions(on: day.weekday) {
                    try done(session, week: week, of: program, on: day, at: 18 * 60 + 40)
                }
            } else if !missed.contains(day) {
                for session in program.sessions(on: day.weekday) {
                    let short = (Int(day.iso.suffix(2)) ?? 1).isMultiple(of: 4)
                    try done(session, week: week, of: program, on: day, short: short)
                }
            }
            day = day.adding(days: 1)
        }
    }
}
