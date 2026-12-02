import Core
import Training

/// A page of the Progress tab: one chip on one of its periods (design/export/app/progress.dc.html; plan
/// 2026-12-02-progress). Every word and number the screen shows, and the values its charts draw.
public nonisolated struct ProgressPage: Equatable, Sendable {
    /// Between the arrows: the page's dates, or on Program the program's name.
    public let label: String
    /// At the right of Main lifts: Program's dates (16a). Nil on the other chips.
    public let dates: String?
    /// An earlier page exists.
    /// Which of its chip's pages it is, 0 the latest: the index asked for, held to the pages there are.
    let index: Int
    public let canGoBack: Bool
    public let canGoForward: Bool
    /// Strength · Consistency · Protocols.
    public let hero: [Stat]
    /// The program's main lifts. None with no program.
    public let lifts: [LiftTile]
    /// All exercises' line: "48 exercises · history, records, how-to".
    public let exercises: String
    /// Every PR of the page, the newest first.
    public let records: [RecentRecord]
    public let training: TrainingSection

    /// Page `index` of `chip`, 0 the latest; an index past the last page is the last.
    init(_ history: ProgressHistory, chip: ProgressChip, index: Int) {
        let periods = ProgressPeriod.periods(
            of: chip, today: history.today, since: history.firstDay, runs: history.runs)
        let index = min(max(index, 0), periods.count - 1)
        let period = periods[index]
        self.index = index
        label = period.label
        dates = period.dates
        canGoBack = index < periods.count - 1
        canGoForward = index > 0
        let tiles = (history.program?.mainLifts ?? []).map {
            LiftTile.tile(of: $0.lift, on: chip, over: period, in: history)
        }
        lifts = tiles.map(\.tile)
        let changes = tiles.compactMap(\.change)
        let strength = changes.isEmpty ? nil : changes.reduce(0, +) / Double(changes.count)
        // A program's page is its run's workouts; a page of dates, the workouts of those days.
        let entries = period.run.map(history.entries(of:)) ?? history.entries(in: period.days)
        hero = [
            Stat(value: strength.map { PercentChange($0).text } ?? TrainingTile.none, label: "Strength"),
            Stat(value: Self.consistency(over: period, in: history), label: "Consistency"),
            Stat(value: Self.protocols(of: entries), label: "Protocols"),
        ]
        exercises = "\(history.exerciseCount) exercises · history, records, how-to"
        records = RecentRecord.records(of: entries, today: history.today)
        training = TrainingSection(on: chip, over: period, in: history)
    }

    /// Of the sessions due in the page, every run's, each up to its own last day, the share done; a session counts
    /// where it was done (rule 12).
    private static func consistency(over period: ProgressPeriod, in history: ProgressHistory) -> String {
        let tallies = (period.run.map { [$0] } ?? history.runs).map {
            $0.progress.tally(in: period.days, endingOn: $0.lastDay)
        }
        return percent(done: tallies.map(\.done).reduce(0, +), of: tallies.map(\.due).reduce(0, +))
    }

    /// Of the protocols the page's workouts' sessions hold, warm-up and post-workout alike, the share ticked
    /// (rule 13).
    private static func protocols(of entries: [HistoryEntry]) -> String {
        let held = entries.flatMap { entry in
            [ProtocolPart.warmUp, .postWorkout].flatMap { part in
                entry.session.protocols(part).map { entry.record.ticked.contains(ProtocolTick(part, $0.name)) }
            }
        }
        return percent(done: held.filter { $0 }.count, of: held.count)
    }

    private static func percent(done: Int, of all: Int) -> String {
        all == 0 ? TrainingTile.none : "\(Int((Double(done) / Double(all) * 100).rounded()))%"
    }
}
