/// A block's So far, on its sheet, for the block the run is in: Sessions, Avg RPE and PRs (overview-decisions, turn
/// 12a, Locked: "Sessions (done ÷ planned so far) · Avg RPE (of the RPEs logged in the block) · PRs (set in the
/// block)"). Drawn as the overview demo draws it (design/export/app/program.dc.html, the Hypertrophy sheet):
/// "12 / 25", "7.6", "3", with "Week 3 of 5" at the label's right.
public nonisolated struct BlockSoFar: Equatable, Sendable {
    /// At the label's right: where the run is in the block, "Week 3 of 5".
    public let note: String
    /// "12 / 25": of every session of the block's weeks, those a finished workout did, as its row counts them.
    public let sessions: String
    /// The mean of the block's workouts' average RPEs, as the Program summary takes it; "—" with none rated.
    public let averageRPE: String
    /// The PRs its workouts set, each judged against every workout before it, as History and Session detail judge them.
    public let records: String

    /// The three, as the card draws them.
    public var stats: [Stat] {
        [
            Stat(value: sessions, label: "Sessions"),
            Stat(value: averageRPE, label: "Avg RPE"),
            Stat(value: records, label: "PRs"),
        ]
    }

    package init(note: String, sessions: String, averageRPE: String, records: String) {
        self.note = note
        self.sessions = sessions
        self.averageRPE = averageRPE
        self.records = records
    }

    /// The block at `index`'s, from `entries`, the app's finished workouts as History knows them. Nil for a block the
    /// run is not in.
    init?(ofBlock index: Int, progress: RunProgress, entries: [HistoryEntry]) {
        guard progress.block == index, let note = progress.line(ofBlock: index) else { return nil }
        let program = progress.program
        let weeks = program.weeks(ofBlock: index)
        let ids = Set(progress.workouts.compactMap(\.id))
        let workouts = entries.filter { entry in
            weeks.contains(entry.record.week) && entry.record.id.map(ids.contains) == true
        }
        let sessions = WeeksBlock.all(of: program, progress: progress)[index].weeks.flatMap(\.sessions)
        let rated = workouts.compactMap(\.summary.averageRPE)
        self.note = note
        self.sessions = "\(sessions.filter(\.isDone).count) / \(sessions.count)"
        averageRPE = rated.isEmpty ? RunProgress.undated : SummaryStat.rpe(rated.reduce(0, +) / Double(rated.count))
        records = "\(workouts.map(\.summary.records.count).reduce(0, +))"
    }
}
