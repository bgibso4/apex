import Core
import Foundation
import OSLog
import Training

/// Calendar (Calendar Demo; calendar-decisions, the Locked table): a month at a time, each day by the record, from
/// the month of the first workout to the month the run the app is on ends. Made from the two reads the app already
/// has: the run as Home sees it (`RunProgress`: its planned days, its week, its blocks) and History's one read of
/// every finished workout. Read whole when it is made, and again when it is next shown after storage rang.
@Observable public final class CalendarModel: Identifiable {
    /// The month shown.
    public private(set) var month: Month
    private var entries: Loaded<[HistoryEntry]> = .loaded([])
    private var progress: RunProgress?
    private var weekOpens: Weekday = .sunday
    private var today: Day
    /// The run's sessions by day, worked out once a read (`RunProgress.planned`).
    private var planned: [Day: [RunSession]] = [:]
    private var isStale = false

    /// History's button. Whoever pushed Calendar sets it.
    var showHistory: () -> Void = {}

    private let storage: HistoryStorage
    private let programs: [Program]
    private let source: () -> Source
    private let logger = Logger(subsystem: "com.cadre.apex", category: "ScreenModels")

    /// What Calendar is shown of the app's other read, at each read: the day it is, the run the app is on (nil with
    /// none) and the day its weeks open on.
    struct Source {
        let today: Day
        let progress: RunProgress?
        let weekOpens: Weekday
    }

    init(storage: HistoryStorage, programs: [Program], source: @escaping () -> Source) {
        self.storage = storage
        self.programs = programs
        self.source = source
        let today = source().today
        self.today = today
        month = Month(containing: today)
        read()
    }

    /// "August 2026".
    public var title: String { month.title }

    /// The weekday letters over the grid, from the day the run's week opens on (Ben, 2026-11-29: Sunday).
    public var letters: [String] { weekOpens.week.map(\.letter) }

    /// The month's rows, or the failure of the read.
    public var rows: Loaded<[CalendarRow]> { entries.map(rows(of:)) }

    /// Whether ‹ can move: back to the month of the first workout (Locked "Range").
    public var canGoBack: Bool { month > first }
    /// Whether › can move: on to the month the run the app is on ends, and no further.
    public var canGoForward: Bool { month < last }
    /// Off today's month: the month row shows Today (2c).
    public var isOffToday: Bool { month != Month(containing: today) }

    public func previous() {
        if canGoBack { month = month.adding(months: -1) }
    }

    public func next() {
        if canGoForward { month = month.adding(months: 1) }
    }

    /// The month row's Today.
    public func backToToday() { month = Month(containing: today) }

    /// The History button: the session list on its own page.
    public func openHistory() { showHistory() }

    /// Storage changed (the bell): read again when next shown.
    public func storageChanged() { isStale = true }

    /// Calendar is shown: read again if storage changed since the last read.
    public func appear() {
        if isStale { read() }
    }

    private func read() {
        isStale = false
        let source = source()
        today = source.today
        progress = source.progress
        weekOpens = source.weekOpens
        planned = source.progress?.planned ?? [:]
        entries = .reading("Calendar", logger: logger) {
            try HistoryEntry.entries(of: storage.history(), programs: programs)
        }
        month = min(max(month, first), last)
    }

    /// The month of the first workout, or today's.
    private var first: Month {
        guard case .loaded(let entries) = entries, let earliest = entries.map(\.day).min() else {
            return Month(containing: today)
        }
        return Month(containing: min(earliest, today))
    }

    /// The month the run the app is on ends, or today's.
    private var last: Month {
        let end = progress.flatMap { $0.run.lastDay(of: $0.program) } ?? today
        return Month(containing: max(end, today))
    }

    private func rows(of entries: [HistoryEntry]) -> [CalendarRow] {
        let days = month.days
        let byDay = Dictionary(grouping: entries, by: \.day)
        let labels = Dictionary(grouping: labels(of: entries), by: \.day)
        var rows: [CalendarRow] = []
        var start = month.first.adding(days: -weekOpens.days(until: month.first.weekday))
        while let lastDay = days.last, start <= lastDay {
            let week = (0..<7).map { start.adding(days: $0) }.map { day in
                days.contains(day) ? cell(day, done: byDay[day] ?? []) : nil
            }
            rows += week.compactMap { $0?.day }.flatMap { labels[$0]?.map(\.row) ?? [] }
            rows.append(.week(week))
            start = start.adding(days: 7)
        }
        return rows
    }

    private func cell(_ day: Day, done: [HistoryEntry]) -> CalendarDay {
        let mark: CalendarDay.Mark =
            if !done.isEmpty {
                done.contains { entry in progress.map { entry.run.isSameRun(as: $0.run) } ?? false }
                    ? .done : .doneEarlier
            } else if day == today {
                .today
            } else if let progress, planned[day] != nil {
                progress.isNotLogged(plannedOn: day) ? .notLogged : .planned
            } else {
                .none
            }
        return CalendarDay(day: day, number: day.dayOfMonth, mark: mark, isToday: day == today)
    }

    /// The program and block rows of every run Calendar knows: those with a workout, and the run the app is on. An
    /// earlier run's block is named only once it has a workout on or after the block's first day.
    private func labels(of entries: [HistoryEntry]) -> [(day: Day, row: CalendarRow)] {
        var runs: [LabelledRun] = []
        if let progress { runs.append(LabelledRun(run: progress.run, program: progress.program, lastDone: nil)) }
        for entry in entries {
            if let index = runs.firstIndex(where: { $0.run.isSameRun(as: entry.run) }) {
                if let lastDone = runs[index].lastDone { runs[index].lastDone = max(lastDone, entry.day) }
            } else {
                runs.append(LabelledRun(run: entry.run, program: entry.program, lastDone: entry.day))
            }
        }
        return runs.flatMap(\.labels)
    }
}

/// A run whose program and blocks Calendar names: the run the app is on (nil `lastDone`: every block), or an
/// earlier one with the day of its last workout.
private nonisolated struct LabelledRun {
    let run: ProgramRun
    let program: Program
    var lastDone: Day?

    var labels: [(day: Day, row: CalendarRow)] {
        let start = run.startedOn.monthAndDay
        let line =
            program.blocks.count > 1
            ? "\(program.name) · \(program.blocks[0].name) · \(start)" : "\(program.name) · \(start)"
        let blocks: [(day: Day, row: CalendarRow)] = program.blocks.indices.dropFirst().compactMap { index in
            let week = program.weeks(ofBlock: index).lowerBound
            guard let day = run.firstDay(ofWeek: week, of: program), lastDone.map({ day <= $0 }) ?? true
            else { return nil }
            return (day, .block("\(program.blocks[index].name) · Week \(week)"))
        }
        return [(run.startedOn, .program(line))] + blocks
    }
}

extension CalendarModel: nonisolated Hashable {
    public nonisolated static func == (lhs: CalendarModel, rhs: CalendarModel) -> Bool { lhs === rhs }
    public nonisolated func hash(into hasher: inout Hasher) { hasher.combine(ObjectIdentifier(self)) }
}
