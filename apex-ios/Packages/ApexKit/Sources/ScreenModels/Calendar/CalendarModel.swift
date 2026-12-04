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
    /// The day picked: today when Calendar opens (Locked "Open state"). Flipping the month keeps it.
    public private(set) var selected: Day
    /// The picked day's cards (`CalendarDayCard`). Empty while the read has failed.
    public private(set) var cards: [CalendarDayCard] = []
    private var entries: Loaded<[HistoryEntry]> = .loaded([])
    /// The logged runs, read with the workouts, and where each goes (`CardioFold`).
    private var runs: [LoggedRun] = []
    /// The days a finished workout counts for: done, as on both week strips (`HistoryStorage.finishedWorkoutDays`).
    private var doneDays: Set<Day> = []
    private var fold = CardioFold(runs: [], workouts: [])
    /// The units a run's line is written in.
    private var measures = Measures.standard
    private var progress: RunProgress?
    private var weekOpens: Weekday = .sunday
    private var today: Day
    /// The sessions each run planned by day, with the run that planned them, worked out once a read
    /// (`RunProgress.planned`): the run the app is on's, and each ended run's up to its last day.
    private var planned: [Day: PlannedDay] = [:]
    private var isStale = false

    /// History's button. Whoever pushed Calendar sets it.
    var showHistory: () -> Void = {}
    /// A done card: opens the workout's Session detail. Whoever pushed Calendar sets it.
    var showWorkout: (UUID) -> Void = { _ in }
    /// Today's card and an upcoming one: open the session's preview. Whoever pushed Calendar sets it.
    var showSession: (SessionPreview) -> Void = { _ in }

    private let storage: any HistoryStorage & ProgramsStorage & UnitsStorage & RunLogStorage
    private let programs: [Program]
    private let recovery: (any RecoverySource)?
    private let source: () -> Source
    private let logger = Logger(subsystem: "com.cadre.apex", category: "ScreenModels")

    /// What Calendar is shown of the app's other read, at each read: the day it is, the run the app is on (nil with
    /// none) and the day its weeks open on.
    struct Source {
        let today: Day
        let progress: RunProgress?
        let weekOpens: Weekday
    }

    /// `recovery` is where a card's Recovery · Sleep · Strain are read from; nil for none.
    init(
        storage: any HistoryStorage & ProgramsStorage & UnitsStorage & RunLogStorage,
        programs: [Program],
        recovery: (any RecoverySource)?,
        source: @escaping () -> Source
    ) {
        self.storage = storage
        self.programs = programs
        self.recovery = recovery
        self.source = source
        let today = source().today
        self.today = today
        month = Month(containing: today)
        selected = today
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

    /// The month row's Today: today's month, today picked.
    public func backToToday() {
        month = Month(containing: today)
        pick(today)
    }

    /// A day of the month tapped: its cards under the month.
    public func pick(_ day: Day) {
        selected = day
        cards = cards(on: day)
    }

    /// A card tapped: a done one opens its workout's Session detail, today's and an upcoming one the preview of
    /// its session, the est. 1RMs and the units read as it opens (a failed read is said on the preview). A missed or rest
    /// card opens nothing.
    public func open(_ card: CalendarDayCard) {
        switch card.target {
        case .workout(let id):
            showWorkout(id)
        case .session(let planned, let day):
            // A card has a session to open only from the run read with it.
            guard let progress else { return }
            showSession(
                SessionPreview(
                    of: planned.session,
                    inWeek: planned.week,
                    day: day,
                    in: progress,
                    maxes: storage.readEstimatedMaxes(logger: logger),
                    measures: storage.readMeasures(logger: logger)))
        case nil:
            break
        }
    }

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
        var planned: [Day: PlannedDay] = [:]
        var runs: [LoggedRun] = []
        var doneDays: Set<Day> = []
        entries = .reading("Calendar", logger: logger) {
            let history = try storage.history()
            runs = try storage.loggedRuns()
            doneDays = try storage.finishedWorkoutDays()
            planned = PlannedDay.ended(in: history.runs, before: source.progress?.run, programs: programs, on: today)
            return try HistoryEntry.entries(of: history, programs: programs)
        }
        self.runs = runs
        self.doneDays = doneDays
        if case .loaded(let entries) = entries { fold = CardioFold(runs: runs, workouts: entries.map(\.record)) }
        measures = storage.readMeasures(logger: logger)
        if let progress = source.progress {
            for (day, sessions) in progress.planned {
                planned[day] = PlannedDay(progress: progress, sessions: sessions)
            }
        }
        self.planned = planned
        month = min(max(month, first), last)
        cards = cards(on: selected)
    }

    /// The month of the first workout or run, or today's.
    private var first: Month {
        guard case .loaded(let entries) = entries, let earliest = (entries.map(\.day) + runs.map(\.day)).min() else {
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
        let runDays = Set(runs.map(\.day))
        let labels = Dictionary(grouping: labels(of: entries), by: \.day)
        var rows: [CalendarRow] = []
        var start = month.first.adding(days: -weekOpens.days(until: month.first.weekday))
        while let lastDay = days.last, start <= lastDay {
            let week = (0..<7).map { start.adding(days: $0) }.map { day in
                days.contains(day) ? cell(day, isDone: doneDays.contains(day), hasCardio: runDays.contains(day)) : nil
            }
            rows += week.compactMap { $0?.day }.flatMap { labels[$0]?.map(\.row) ?? [] }
            rows.append(.week(week))
            start = start.adding(days: 7)
        }
        return rows
    }

    private func cell(_ day: Day, isDone: Bool, hasCardio: Bool) -> CalendarDay {
        let mark: CalendarDay.Mark =
            if isDone {
                .done
            } else if day == today {
                .today
            } else if let plan = planned[day] {
                plan.progress.isNotLogged(plannedOn: day) ? .notLogged : .planned
            } else {
                .none
            }
        return CalendarDay(day: day, number: day.dayOfMonth, mark: mark, hasCardio: hasCardio)
    }

    /// The cards of `day`: a card for each workout done that date, in the order done (the second "Same day"),
    /// else the run's plan for it ("Not logged" behind today with none done), else its rest.
    private func cards(on day: Day) -> [CalendarDayCard] {
        guard case .loaded(let entries) = entries else { return [] }
        let done = entries.filter { $0.day == day }.sorted { $0.record.startedAt < $1.record.startedAt }
        if !done.isEmpty {
            let recovery = recovery(on: day)
            return done.enumerated().map { index, entry in
                CalendarDayCard(
                    done: entry,
                    eyebrow: index == 0 ? eyebrow(of: entry) : "Same day",
                    showsTime: done.count > 1,
                    cardio: lines(fold.runs(with: entry.record)),
                    recovery: recovery
                )
            }
        }
        let week = progress.flatMap { $0.run.week(on: day, of: $0.program) }
        guard let plan = planned[day], let first = plan.sessions.first else {
            return [
                CalendarDayCard(
                    eyebrow: eyebrow(on: day, week: week),
                    title: "Rest day",
                    line: nil,
                    cardio: lines(fold.runs(on: day)),
                    recovery: nil
                )
            ]
        }
        // An ended run's day is headed by its program's name, as its done cards are (`eyebrow(of:)`).
        let isCurrent = progress.map { plan.progress.run.isSameRun(as: $0.run) } ?? false
        let eyebrow =
            isCurrent
            ? eyebrow(on: day, week: week)
            : SessionCard.eyebrow(on: day, today: today, after: [plan.progress.program.name])
        let sessions = plan.sessions.map(\.session)
        let missed = plan.progress.isNotLogged(plannedOn: day)
        // Two sessions planned on one day share a card; it opens the first's preview (a default: not designed).
        return [
            CalendarDayCard(
                eyebrow: eyebrow,
                title: SessionCard.title(of: sessions),
                line: missed ? "Not logged" : SessionPlan.count(of: sessions),
                cardio: lines(fold.runs(on: day)),
                recovery: day == today ? recovery(on: day) : nil,
                // Only the run the app is on opens a session's preview (`open(_:)`).
                target: missed || !isCurrent ? nil : .session(first, day: day)
            )
        ]
    }

    /// Runs in words, in the order given (`CardioFold`'s: oldest first).
    private func lines(_ runs: [LoggedRun]) -> [CardioLine] {
        runs.map { CardioLine($0, measures: measures) }
    }

    /// A done card's eyebrow: the day, the week and block its date falls in (a session moved into the next week
    /// is headed by that week, as the grid's rows are) in the run the app is on, its program's name in an earlier
    /// one (the demo's "Thu, Jul 16 · Foundations"), and "Without a program" for a workout of none.
    private func eyebrow(of entry: HistoryEntry) -> String {
        guard let ofRun = entry.ofRun else {
            return SessionCard.eyebrow(on: entry.day, today: today, after: [WithoutProgram.line])
        }
        guard let progress, ofRun.run.isSameRun(as: progress.run) else {
            return SessionCard.eyebrow(on: entry.day, today: today, after: [ofRun.program.name])
        }
        return eyebrow(on: entry.day, week: progress.run.week(on: entry.day, of: progress.program))
    }

    /// "Thu, Aug 13 · Week 2 · Hypertrophy", or the day alone outside the run.
    private func eyebrow(on day: Day, week: Int?) -> String {
        let block = week.flatMap { progress?.program.blockName(ofWeek: $0) }
        return SessionCard.eyebrow(on: day, today: today, after: [week.map { "Week \($0)" }, block])
    }

    /// The day's recovery: nil with no source, nothing that day, or a read that failed (logged: context from
    /// outside the app takes nothing away, as on Home and Session detail).
    private func recovery(on day: Day) -> SessionDetailPage.ThatDay? {
        guard let recovery else { return nil }
        do {
            return try recovery.recovery(on: day, days: 1).map { SessionDetailPage.ThatDay($0, on: day) }
        } catch {
            logger.error("Recovery could not be read: \(String(describing: error), privacy: .public)")
            return nil
        }
    }

    /// The program and block rows of every run Calendar knows: those with a workout, and the run the app is on. An
    /// earlier run's block is named only once it has a workout on or after the block's first day.
    private func labels(of entries: [HistoryEntry]) -> [(day: Day, row: CalendarRow)] {
        var runs: [LabelledRun] = []
        if let progress { runs.append(LabelledRun(run: progress.run, program: progress.program, lastDone: nil)) }
        // A workout without a program labels no run.
        for entry in entries {
            guard let ofRun = entry.ofRun else { continue }
            if let index = runs.firstIndex(where: { $0.run.isSameRun(as: ofRun.run) }) {
                if let lastDone = runs[index].lastDone { runs[index].lastDone = max(lastDone, entry.day) }
            } else {
                runs.append(LabelledRun(run: ofRun.run, program: ofRun.program, lastDone: entry.day))
            }
        }
        return runs.flatMap(\.labels)
    }
}

/// A day's planned sessions and the run that planned them, whose record says whether the day was missed.
private nonisolated struct PlannedDay {
    let progress: RunProgress
    let sessions: [RunSession]

    /// Each ended run's plan, up to its last day, as on Home's This week (`HomeEndedRun`), and before the day the
    /// next run started (`current`, the run the app is on, or a later ended one): the day a program is switched is
    /// the next run's. A day it planned and nothing was logged on is then missed, never rest (Ben, 2026-12-02, issue
    /// 234). A run of a program this build lacks plans nothing.
    static func ended(
        in history: [RunHistory],
        before current: ProgramRun?,
        programs: [Program],
        on today: Day
    ) -> [Day: Self] {
        let starts = (history.map(\.run.startedOn) + [current?.startedOn].compactMap { $0 }).sorted()
        var planned: [Day: Self] = [:]
        for run in history {
            guard let last = run.endedOn, let program = programs.first(where: { $0.id == run.run.programID }) else {
                continue
            }
            let next = starts.first { $0 > run.run.startedOn }
            let progress = RunProgress(run: run.run, of: program, on: today, workouts: run.workouts)
            for (day, sessions) in progress.planned(through: min(last, next?.adding(days: -1) ?? last)) {
                planned[day] = Self(progress: progress, sessions: sessions)
            }
        }
        return planned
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
