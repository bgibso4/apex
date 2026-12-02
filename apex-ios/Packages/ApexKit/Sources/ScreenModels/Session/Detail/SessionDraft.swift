import Core
import Foundation
import Training

/// Edit session's changes, held until ✓ (session-decisions, Locked: "Edit in place"): when it started and how
/// long it took, every set logged, the ratings and the protocols ticked. Nothing is written until ✓, which saves
/// `edit` in one write; ✓ is blue while `isChanged`.
public nonisolated struct SessionDraft: Equatable, Sendable {
    /// When it started: Date and Start's pills both change it, in the workout's zone.
    public var startedAt: Date
    /// Duration's pill: minutes from the start, at least 1, so it never ends before it starts.
    public var durationMinutes: Int {
        get { minutes }
        set { minutes = max(1, newValue) }
    }
    /// Where he was: the pills and Ends read in it.
    public let zone: TimeZone
    public private(set) var ratings: [Exercise.ID: Int]
    public private(set) var ticked: Set<ProtocolTick>
    /// The Note field and each exercise's: text of only spaces is no note.
    public var notes: WorkoutNotes
    private var minutes: Int
    /// Each set logged, by exercise, numbered from 1. A set added in edit has no moment until it is saved.
    private var sets: [LoggedSet]
    private let saved: SessionEdit

    /// Of a finished workout. Nil for one in progress.
    public init?(_ record: WorkoutRecord) {
        guard let saved = SessionEdit(record), let minutes = record.minutes else { return nil }
        self.saved = saved
        startedAt = saved.startedAt
        zone = record.zone
        self.minutes = minutes
        sets = saved.sets
        ratings = saved.ratings
        ticked = saved.ticked
        notes = saved.notes
    }

    /// Date's pill: "Thu, Aug 20", the start's day where he was.
    public var dateLabel: String { Day(startedAt, in: zone).weekdayMonthAndDay }

    /// Start's pill: "7:02 am".
    public var startLabel: String { WorkoutComplete.time(startedAt, in: zone) }

    /// Date's calendar: a day picked moves the start to it and keeps its time, in the workout's zone.
    public var day: Date {
        get { startedAt }
        set { startedAt = combining([.year, .month, .day], of: newValue) }
    }

    /// Start's wheels: a time picked moves the start to it and keeps its day, in the workout's zone.
    public var timeOfDay: Date {
        get { startedAt }
        set { startedAt = combining([.hour, .minute], of: newValue) }
    }

    /// Duration's first wheel: its whole hours.
    public var durationHours: Int {
        get { minutes / 60 }
        set { durationMinutes = newValue * 60 + durationRestMinutes }
    }

    /// Duration's second wheel: the minutes over its hours.
    public var durationRestMinutes: Int {
        get { minutes % 60 }
        set { durationMinutes = durationHours * 60 + newValue }
    }

    /// "Ends 8:25 am", under the When card.
    public var ends: String { "Ends \(WorkoutComplete.time(finishedAt, in: zone))" }

    /// "1 h 23 m", "54 min": Duration's pill, as Time is written on the top card.
    public var duration: String {
        let (hours, rest) = minutes.quotientAndRemainder(dividingBy: 60)
        return hours > 0 ? "\(hours) h \(rest) m" : "\(rest) min"
    }

    /// The draft differs from what is stored. Undoing every change makes it false again.
    public var isChanged: Bool { edit != saved }

    /// What ✓ saves.
    public var edit: SessionEdit {
        let end = finishedAt
        var edit = saved
        edit.startedAt = startedAt
        // The stored end is kept while the times are as they were: a workout rounded to its minutes moves nothing.
        edit.finishedAt =
            startedAt == saved.startedAt && minutes == Self.minutes(of: saved) ? saved.finishedAt : end
        edit.sets = sets.map { $0.with(loggedAt: $0.loggedAt ?? edit.finishedAt) }
        edit.ratings = ratings
        edit.ticked = ticked
        edit.notes = notes
        return edit
    }

    /// The numbers of the exercise's sets, in order.
    public func sets(of exerciseID: Exercise.ID) -> [SetValues] {
        sets.filter { $0.exerciseID == exerciseID }.map(\.values)
    }

    /// A set's numbers, as typed into its fields.
    public mutating func change(_ exerciseID: Exercise.ID, set number: Int, to values: SetValues) {
        guard let index = index(of: exerciseID, number) else { return }
        sets[index] = sets[index].with(values: values)
    }

    /// Add set: a set after the last, with its numbers.
    public mutating func addSet(to exerciseID: Exercise.ID) {
        guard let last = sets.last(where: { $0.exerciseID == exerciseID }) else { return }
        let index = sets.lastIndex { $0.exerciseID == exerciseID }.map { $0 + 1 } ?? sets.endIndex
        sets.insert(last.with(number: last.number + 1, loggedAt: .some(nil)), at: index)
    }

    /// A set swiped to its trash: the sets after it move up a number. The last set of an exercise takes its card,
    /// its rating and its note with it.
    public mutating func removeSet(of exerciseID: Exercise.ID, number: Int) {
        guard let index = index(of: exerciseID, number) else { return }
        sets.remove(at: index)
        sets = sets.map { set in
            guard set.exerciseID == exerciseID, set.number > number else { return set }
            return set.with(number: set.number - 1)
        }
        if !sets.contains(where: { $0.exerciseID == exerciseID }) { removeExercise(exerciseID) }
    }

    /// The remove-exercise trash, confirmed: every set of it goes, its rating and its note ("Its sets and note go
    /// with it").
    public mutating func removeExercise(_ exerciseID: Exercise.ID) {
        sets.removeAll { $0.exerciseID == exerciseID }
        ratings[exerciseID] = nil
        notes[exerciseID] = ""
    }

    /// The RPE field: nil clears it; a rating outside 6 to 10, which the live workout's slider never gives and the
    /// table refuses, changes nothing.
    public mutating func rate(_ exerciseID: Exercise.ID, _ rpe: Int?) {
        guard rpe.map(Self.ratings.contains) ?? true else { return }
        ratings[exerciseID] = rpe
    }

    /// The ratings an exercise can have.
    private static let ratings = 6...10

    /// A protocol's circle.
    public mutating func toggle(_ tick: ProtocolTick) {
        if ticked.contains(tick) { ticked.remove(tick) } else { ticked.insert(tick) }
    }

    private var finishedAt: Date { startedAt.addingTimeInterval(Double(minutes) * 60) }

    /// The start with `parts` taken from `date`, both read in the workout's zone.
    private func combining(_ parts: Set<Calendar.Component>, of date: Date) -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        let all: Set<Calendar.Component> = [.year, .month, .day, .hour, .minute, .second, .nanosecond]
        var start = calendar.dateComponents(all, from: startedAt)
        let picked = calendar.dateComponents(parts, from: date)
        for part in parts { start.setValue(picked.value(for: part), for: part) }
        // Every part is a real one of a real date, so the calendar always gives one; kept as it was otherwise.
        return calendar.date(from: start) ?? startedAt
    }

    private func index(of exerciseID: Exercise.ID, _ number: Int) -> Int? {
        sets.firstIndex { $0.exerciseID == exerciseID && $0.number == number }
    }

    private static func minutes(of edit: SessionEdit) -> Int {
        max(1, Int((edit.finishedAt.timeIntervalSince(edit.startedAt) / 60).rounded()))
    }
}

nonisolated extension LoggedSet {
    /// The set with one of its parts changed: `loggedAt` given as `.some(nil)` makes it a set not yet logged.
    fileprivate func with(number: Int? = nil, values: SetValues? = nil, loggedAt: Date?? = nil) -> LoggedSet {
        LoggedSet(
            exerciseID: exerciseID,
            number: number ?? self.number,
            values: values ?? self.values,
            loggedAt: loggedAt ?? self.loggedAt,
            restSkipped: restSkipped
        )
    }
}
