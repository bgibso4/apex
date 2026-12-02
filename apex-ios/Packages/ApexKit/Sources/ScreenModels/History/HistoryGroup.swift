import Core
import Foundation
import Training

/// A run's workouts in History (history-decisions, "Grouping"): headed by its program and first day ("Pillars ·
/// Aug 3", solid), counted ("35 sessions"), and in cards: a block starts one under its dotted label ("Strength · Sep
/// 7"), a new month one with no label (2a).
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
    /// "35 sessions". Nil while a pill, the search or the filter narrows the list: the count is of the run.
    public let count: String?
    public let cards: [Card]

    /// `entries`, newest first, as groups. A day with two workouts among `all` shows each one's time.
    static func groups(of entries: [HistoryEntry], all: [HistoryEntry], counted: Bool) -> [Self] {
        let twice = Set(Dictionary(grouping: all, by: \.day).filter { $0.value.count > 1 }.keys)
        var groups: [Self] = []
        var start = entries.startIndex
        while start < entries.endIndex {
            let run = entries[start].runID
            let end = entries[start...].firstIndex { $0.runID != run } ?? entries.endIndex
            groups.append(Self(entries[start..<end], counted: counted, twice: twice))
            start = end
        }
        return groups
    }

    private init(_ entries: ArraySlice<HistoryEntry>, counted: Bool, twice: Set<Day>) {
        let first = entries[entries.startIndex]
        let program = first.program
        id = first.runID
        title = "\(program.name) · \(first.run.startedOn.monthAndDay)"
        count = counted ? (entries.count == 1 ? "1 session" : "\(entries.count) sessions") : nil
        var cards: [Card] = []
        var rows: [HistoryRow] = []
        var label: String?
        var place: (block: Int?, month: String)?
        for entry in entries {
            // The block of the day it was done, as the demo dates a row: a session left from a week before
            // goes under the block it was done in.
            let week = entry.run.week(on: entry.day, of: program) ?? entry.record.week
            let block = program.blockIndex(ofWeek: week)
            let month = String(entry.day.iso.prefix(7))
            if let place, place == (block, month) {
                rows.append(HistoryRow(entry, showsTime: twice.contains(entry.day)))
                continue
            }
            if !rows.isEmpty { cards.append(Card(id: cards.count, label: label, rows: rows)) }
            label = place?.block == block ? nil : Self.label(ofBlock: block, of: program, in: entry.run)
            rows = [HistoryRow(entry, showsTime: twice.contains(entry.day))]
            place = (block, month)
        }
        cards.append(Card(id: cards.count, label: label, rows: rows))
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
