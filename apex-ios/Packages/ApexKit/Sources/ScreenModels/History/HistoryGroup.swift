import Core
import Foundation
import Training

/// A run's workouts in History (history-decisions, "Grouping"): headed by its program and first day ("Pillars ·
/// Aug 3", solid), counted ("35 sessions"), and in cards: a block starts one under its dotted label ("Strength · Sep
/// 7"), a new month one with no label (2a). A logged run on its own row sits in the run its date falls in.
public nonisolated struct HistoryGroup: Identifiable, Equatable, Sendable {
    public struct Card: Identifiable, Equatable, Sendable {
        /// Its place in the group.
        public let id: Int
        /// The block it starts, for a program of more than one block.
        public let label: String?
        public let rows: [HistoryRow]
    }

    /// What it groups (`HistoryItem.groupID`: the run's stored id, or the groups of no run) and its first row's id: a
    /// run's workouts split by one without a program are two groups, and SwiftUI tells them apart.
    public let id: String
    public let title: String
    /// "35 sessions": the workouts, never the run rows (the demo's lean build). Nil while a pill, the search or the
    /// filter narrows the list: the count is of the run, its every workout, however a workout without a program
    /// splits it; workouts without a program are counted a stretch at a time. Nil for the runs no program run
    /// holds.
    public let count: String?
    public let cards: [Card]

    /// `items`, newest first, as groups. A day with two workouts among `all` shows each one's time.
    static func groups(of items: [HistoryItem], all: [HistoryItem], counted: Bool, measures: Measures) -> [Self] {
        let twice = Set(Dictionary(grouping: all.compactMap(\.entry), by: \.day).filter { $0.value.count > 1 }.keys)
        let ofRuns = Dictionary(grouping: all.compactMap(\.entry).compactMap(\.ofRun?.id), by: \.self)
            .mapValues(\.count)
        var groups: [Self] = []
        var start = items.startIndex
        while start < items.endIndex {
            let group = items[start].groupID
            let end = items[start...].firstIndex { $0.groupID != group } ?? items.endIndex
            let sessions = ofRuns[group] ?? items[start..<end].count { $0.entry != nil }
            groups.append(
                Self(items[start..<end], sessions: counted ? sessions : nil, twice: twice, measures: measures))
            start = end
        }
        return groups
    }

    private init(_ items: ArraySlice<HistoryItem>, sessions: Int?, twice: Set<Day>, measures: Measures) {
        let rows = { (item: HistoryItem) in HistoryRow(item, showsTime: twice.contains(item.day), measures: measures) }
        let first = items[items.startIndex]
        id = "\(first.groupID) \(rows(first).id)"
        guard first.groupID != HistoryItem.runsAlone else {
            // Runs logged with no workout in any program run: one group of their own (not designed).
            title = "Runs"
            count = nil
            cards = [Card(id: 0, label: nil, rows: items.map(rows))]
            return
        }
        // Nil for workouts without a program: no date in the title, no blocks, a card a month.
        let place = first.place
        title = place.map { "\($0.program.name) · \($0.run.startedOn.monthAndDay)" } ?? WithoutProgram.line
        count = sessions.map { $0 == 1 ? "1 session" : "\($0) sessions" }
        var cards: [Card] = []
        var shown: [HistoryRow] = []
        var label: String?
        var last: (block: Int?, month: String)?
        for item in items {
            // The block of the day it was done, as the demo dates a row: a session left from a week before
            // goes under the block it was done in.
            let block = place.flatMap { place in
                (place.run.week(on: item.day, of: place.program) ?? item.entry?.record.place?.week)
                    .flatMap(place.program.blockIndex(ofWeek:))
            }
            let month = String(item.day.iso.prefix(7))
            if let last, last == (block, month) {
                shown.append(rows(item))
                continue
            }
            if !shown.isEmpty { cards.append(Card(id: cards.count, label: label, rows: shown)) }
            label =
                last?.block == block ? nil : place.flatMap { Self.label(ofBlock: block, of: $0.program, in: $0.run) }
            shown = [rows(item)]
            last = (block, month)
        }
        cards.append(Card(id: cards.count, label: label, rows: shown))
        self.cards = cards
    }

    /// "Strength · Sep 7": the block and the day its first week opened. Its name alone when a pause leaves that
    /// day undated; nil for a program of one block.
    private static func label(ofBlock index: Int?, of program: Program, in run: ProgramRun) -> String? {
        guard program.blocks.count > 1, let index else { return nil }
        let name = program.blocks[index].name
        let opened = run.firstDay(ofWeek: program.weeks(ofBlock: index).lowerBound, of: program)
        return opened.map { "\(name) · \($0.monthAndDay)" } ?? name
    }
}
