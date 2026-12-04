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

    /// The run's stored id.
    public let id: String
    public let title: String
    /// "35 sessions": the workouts, never the run rows (the demo's lean build). Nil while a pill, the search or the
    /// filter narrows the list: the count is of the run. Nil for the runs no program run holds.
    public let count: String?
    public let cards: [Card]

    /// `items`, newest first, as groups. A day with two workouts among `all` shows each one's time.
    static func groups(of items: [HistoryItem], all: [HistoryItem], counted: Bool, measures: Measures) -> [Self] {
        let twice = Set(Dictionary(grouping: all.compactMap(\.entry), by: \.day).filter { $0.value.count > 1 }.keys)
        var groups: [Self] = []
        var start = items.startIndex
        while start < items.endIndex {
            let run = items[start].place?.runID
            let end = items[start...].firstIndex { $0.place?.runID != run } ?? items.endIndex
            groups.append(Self(items[start..<end], counted: counted, twice: twice, measures: measures))
            start = end
        }
        return groups
    }

    private init(_ items: ArraySlice<HistoryItem>, counted: Bool, twice: Set<Day>, measures: Measures) {
        let rows = { (item: HistoryItem) in HistoryRow(item, showsTime: twice.contains(item.day), measures: measures) }
        guard let place = items[items.startIndex].place else {
            // Runs logged with no workout in any program run: one group of their own (not designed).
            id = "runs"
            title = "Runs"
            count = nil
            cards = [Card(id: 0, label: nil, rows: items.map(rows))]
            return
        }
        let program = place.program
        id = place.runID
        title = "\(program.name) · \(place.run.startedOn.monthAndDay)"
        let sessions = items.count { $0.entry != nil }
        count = counted ? (sessions == 1 ? "1 session" : "\(sessions) sessions") : nil
        var cards: [Card] = []
        var shown: [HistoryRow] = []
        var label: String?
        var last: (block: Int?, month: String)?
        for item in items {
            // The block of the day it was done, as the demo dates a row: a session left from a week before
            // goes under the block it was done in.
            let week = place.run.week(on: item.day, of: program) ?? item.entry?.record.week
            let block = week.flatMap(program.blockIndex(ofWeek:))
            let month = String(item.day.iso.prefix(7))
            if let last, last == (block, month) {
                shown.append(rows(item))
                continue
            }
            if !shown.isEmpty { cards.append(Card(id: cards.count, label: label, rows: shown)) }
            label = last?.block == block ? nil : Self.label(ofBlock: block, of: program, in: place.run)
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
