import Foundation
import OSLog
import Observation
import Training

/// A workout in progress, as the Workout tab shows it while it runs: its header, its parts, the exercise open and
/// what can be done to it. Every change is written as it happens (decision 4B), then read back, so what is shown
/// is what is stored. Design: `Workout Session Demo` (design/export/app/live.dc.html); APEX README, "Workout
/// session"; workout-notes, "The live workout" and "Logging".
@Observable public final class LiveWorkoutModel {
    /// What the system's dialog or alert asks.
    public enum Question: Equatable, Sendable {
        /// Finish workout with exercises that have nothing logged: how many.
        case finish(left: Int)
        /// Discard workout.
        case discard
        /// A workout started more than four hours ago, found on opening (decision 4, default B).
        case stale
    }

    public let program: Program
    public let session: Program.Session
    public private(set) var record: WorkoutRecord
    /// What the program plans with what was logged laid over it.
    public private(set) var workout: LiveWorkout
    /// The part on show.
    public private(set) var part: WorkoutPart
    /// The exercise whose card is open. One at a time.
    public private(set) var openExercise: Exercise.ID?
    public var question: Question?
    /// The set editor, while its sheet is open: changed by the sheet, kept by ✓ (`saveEdit`).
    public var editor: SetEditor?
    /// The tap played last: the screen's `sensoryFeedback` plays each new one (Ben's picks, `WorkoutMoment`).
    public private(set) var felt: Felt?
    /// A write that failed: the alert says it, and nothing else changed.
    public var failure: StorageFailure?
    public private(set) var failureTitle = ""

    private let storage: any WorkoutStorage
    private let maxes: [Exercise.ID: Double]
    /// What was done in each exercise the last time: read once, as the workout opens.
    private let last: [Exercise.ID: LastTime]
    private let now: () -> Date
    private let zone: () -> TimeZone
    /// Called when the workout is no longer in progress: finished or discarded.
    private let ended: () -> Void
    /// The four-hour question was answered Resume: it is not asked again for this workout.
    private var resumedOld = false
    private let logger = Logger(subsystem: "com.cadre.apex", category: "ScreenModels")

    /// How old an unfinished workout may be before opening it asks what to do (the old app's four hours).
    static let staleAfter: TimeInterval = 4 * 60 * 60

    package init(
        program: Program,
        session: Program.Session,
        record: WorkoutRecord,
        storage: any WorkoutStorage,
        maxes: [Exercise.ID: Double],
        now: @escaping () -> Date,
        zone: @escaping () -> TimeZone,
        ended: @escaping () -> Void
    ) {
        self.program = program
        self.session = session
        self.record = record
        self.storage = storage
        self.maxes = maxes
        self.now = now
        self.zone = zone
        self.ended = ended
        var failed: StorageFailure?
        do {
            last = try storage.lastTimes(of: session.exercises.map(\.exercise.id))
        } catch {
            logger.error("Could not read the last sets: \(String(describing: error), privacy: .public)")
            failed = StorageFailure(reason: String(describing: error))
            last = [:]
        }
        workout = LiveWorkout(program: program, session: session, record: record, maxes: maxes, last: last)
        if let failed {
            failureTitle = "Could not read your last sets"
            failure = failed
        }
        part = session.warmUp.isEmpty ? .exercises : .warmUp
        openExercise = workout.firstUnfinished
        askIfOld()
    }

    /// "Pillars · Week 3": the program and the week, over the session's name.
    public var eyebrow: String { "\(program.name) · Week \(record.week)" }

    /// The tabs across the top: the parts the session has, or none when it has only exercises.
    public var parts: [WorkoutPart] {
        let parts: [WorkoutPart] =
            (session.warmUp.isEmpty ? [] : [.warmUp]) + [.exercises]
            + (session.postWorkout.isEmpty ? [] : [.postWorkout])
        return parts.count == 1 ? [] : parts
    }

    /// "1 of 6 exercises": finished of all, each member of a superset one.
    public var count: String { "\(workout.finishedCount) of \(workout.exercises.count) exercises" }

    /// The protocols of a part, each with whether it is ticked.
    public func protocols(of part: WorkoutPart) -> [ProtocolRow] {
        let (list, stored): ([TrainingProtocol], ProtocolPart) =
            switch part {
            case .warmUp: (session.warmUp, .warmUp)
            case .postWorkout: (session.postWorkout, .postWorkout)
            case .exercises: ([], .warmUp)
            }
        return list.map { item in
            let words = [item.detail, item.minutes.map { "\($0) min" }].compactMap(\.self)
            return ProtocolRow(
                name: item.name,
                // "5 exercises · 5 min", as the demo's rows: what it is made of, then how long.
                line: words.isEmpty ? nil : words.joined(separator: " · "),
                isTicked: record.ticked.contains(ProtocolTick(stored, item.name))
            )
        }
    }

    /// The end button of a part: Continue, until the last part, which has Finish workout (APEX README, "end
    /// buttons"). Continue turns blue once its part is done: every protocol ticked, or every exercise started.
    public func endButton(of part: WorkoutPart) -> EndButton {
        guard part == parts.last || parts.isEmpty else {
            let done =
                part == .exercises ? workout.notStarted == 0 : protocols(of: part).allSatisfy(\.isTicked)
            return .continue(isReady: done)
        }
        return .finish(workout.finish)
    }

    /// The exercises' cards, in the session's order, with the place of the superset each is a member of.
    public var cards: [(card: ExerciseCard, superset: Int?)] {
        workout.exercises.map { (ExerciseCard($0), $0.superset) }
    }

    /// The moment it is now, for the clock and the countdown a screen draws: the model's own clock, so a picture
    /// of a designed state is of one moment.
    public var moment: Date { now() }

    /// "1 of 6 exercises · 4:22": the count and the clock under the header, at `moment`.
    public func headerLine(at moment: Date) -> String {
        "\(count) · \(Self.clock(moment.timeIntervalSince(record.startedAt)))"
    }

    /// "1:42": what is left of the rest running at `moment`, rounded up so it never reads 0:00 while it runs. Nil
    /// when none runs.
    public func restLeft(at moment: Date) -> String? {
        workout.rest(at: moment).map { Self.clock($0.endsAt.timeIntervalSince(moment).rounded(.up)) }
    }

    /// "4:22", "1:04:22".
    static func clock(_ interval: TimeInterval) -> String {
        let seconds = max(0, Int(interval))
        let (hours, rest) = seconds.quotientAndRemainder(dividingBy: 3600)
        let (minutes, secs) = rest.quotientAndRemainder(dividingBy: 60)
        let tail = String(format: "%02d", secs)
        return hours > 0 ? "\(hours):" + String(format: "%02d", minutes) + ":\(tail)" : "\(minutes):\(tail)"
    }

    // MARK: What a tap does

    public func show(_ part: WorkoutPart) { self.part = part }

    /// Continue: the next part.
    public func continueOn() {
        guard let index = parts.firstIndex(of: part), parts.indices.contains(index + 1) else { return }
        part = parts[index + 1]
    }

    /// A closed exercise's row opens its card, and the card that was open closes. A finished one opens too: it is
    /// not locked (workout-notes).
    public func open(_ exerciseID: Exercise.ID) { openExercise = exerciseID }

    /// A set's tick: logs the set with its numbers, or takes a logged one back. A set that cannot be logged yet
    /// (a weight not entered) is left as it is.
    public func tick(_ exerciseID: Exercise.ID, set number: Int) {
        guard
            let entry = workout.exercises.first(where: { $0.exercise.id == exerciseID }),
            let row = entry.rows.first(where: { $0.number == number })
        else { return }
        if row.isLogged {
            if write("Could not take the set back", { try storage.unlogSet(exerciseID: exerciseID, number: number) }) {
                felt(.setUnlogged)
            }
            return
        }
        guard workout.canLog(exerciseID, number) else { return }
        let done = write("Could not log the set") {
            try storage.logSet(exerciseID: exerciseID, number: number, values: row.values, at: now(), in: zone())
        }
        guard done else { return }
        felt(.setLogged)
        // Its last set holds the card open for its RPE row; a superset's member otherwise hands on to the next.
        guard !isWaitingForRating(exerciseID) else {
            openExercise = exerciseID
            return
        }
        if let place = entry.superset, let next = workout.openMember(ofSuperset: place) {
            openExercise = next
        }
    }

    // MARK: The set editor

    /// A tap on a set's weight or reps: the editor opens on its numbers.
    public func edit(_ exerciseID: Exercise.ID, set number: Int) {
        guard
            let entry = workout.exercises.first(where: { $0.exercise.id == exerciseID }),
            let row = entry.rows.first(where: { $0.number == number })
        else { return }
        editor = SetEditor(
            exerciseID: exerciseID, number: number, takesWeight: entry.exercise.takesWeight, values: row.values)
    }

    /// ✓: the numbers are kept for the set, or for every set of the exercise, each staying logged or not. A write
    /// that fails is said, and the editor stays open with what was entered.
    public func saveEdit() {
        guard
            let editor,
            let entry = workout.exercises.first(where: { $0.exercise.id == editor.exerciseID })
        else { return }
        let rows = editor.scope == .allSets ? entry.rows : entry.rows.filter { $0.number == editor.number }
        let values = Dictionary(uniqueKeysWithValues: rows.map { ($0.number, editor.applied(to: $0.values)) })
        guard write("Could not keep the set", { try storage.saveSets(exerciseID: editor.exerciseID, values) }) else {
            return
        }
        self.editor = nil
    }

    /// The close button, a swipe down or a tap outside: nothing is kept.
    public func cancelEdit() { editor = nil }

    // MARK: The RPE row

    /// A step of the RPE row: written as it is set (6 to 10).
    public func rate(_ exerciseID: Exercise.ID, rpe: Int) {
        guard workout.exercises.first(where: { $0.exercise.id == exerciseID })?.rpe != rpe else { return }
        if write("Could not rate the exercise", { try storage.rate(exerciseID: exerciseID, rpe: rpe) }) {
            felt(.rpeStep)
        }
    }

    /// The slider let go with a rating: the card closes, and the next opens: a superset's next member with a set
    /// left, else the first exercise not finished, else none (the live demo). Let go with none, it stays.
    public func ratingLetGo(_ exerciseID: Exercise.ID) {
        guard
            let entry = workout.exercises.first(where: { $0.exercise.id == exerciseID }), entry.rpe != nil,
            openExercise == exerciseID
        else { return }
        openExercise = entry.superset.flatMap(workout.openMember(ofSuperset:)) ?? workout.firstUnfinished
    }

    /// Every set logged and no rating yet: its card stays open on the RPE row.
    private func isWaitingForRating(_ exerciseID: Exercise.ID) -> Bool {
        workout.exercises.first { $0.exercise.id == exerciseID }.map { $0.isFinished && $0.rpe == nil } ?? false
    }

    /// A tap on the countdown.
    public func skipRest() {
        write("Could not skip the rest") { try storage.skipRest() }
    }

    /// A protocol's tick. Optional: it never blocks Continue or Finish workout's colour (workout-notes).
    public func tick(protocol name: String, of part: WorkoutPart) {
        let stored: ProtocolPart = part == .postWorkout ? .postWorkout : .warmUp
        let tick = ProtocolTick(stored, name)
        if record.ticked.contains(tick) {
            write("Could not take the tick back") { try storage.untick(tick) }
        } else {
            if write("Could not tick \(name)", { try storage.tick(tick, at: now(), in: zone()) }) {
                felt(.protocolTicked)
            }
        }
    }

    /// Finish workout, on the last part or in the menu: asks first while an exercise has nothing logged.
    public func askToFinish() {
        if case .left(let count) = workout.finish {
            question = .finish(left: count)
        } else {
            finish(at: now())
        }
    }

    public func confirmFinish() { finish(at: now()) }

    public func askToDiscard() { question = .discard }

    /// Discard workout: nothing logged in it is kept.
    public func confirmDiscard() {
        guard write("Could not discard the workout", { try storage.discardWorkout() }) else { return }
        ended()
    }

    /// The four-hour question's answers. Resume asks nothing more for this workout.
    public func resume() {
        resumedOld = true
        question = nil
    }

    /// Finish as it is: it ends at the last set logged, or when it started if none was.
    public func finishAsItIs() {
        finish(at: record.sets.compactMap(\.loggedAt).max() ?? record.startedAt)
    }

    /// Reads the workout again after another screen changed the data (the bell).
    func show(_ record: WorkoutRecord) {
        self.record = record
        workout = LiveWorkout(program: program, session: session, record: record, maxes: maxes, last: last)
        askIfOld()
    }

    /// Asks the four-hour question when the workout is that old and nothing else is being asked: on opening, and
    /// on every read after, so an app left open overnight asks when it comes back (it reads again then).
    private func askIfOld() {
        guard !resumedOld, question == nil, now().timeIntervalSince(record.startedAt) > Self.staleAfter else { return }
        question = .stale
    }

    // MARK: Writing

    private func finish(at moment: Date) {
        guard write("Could not finish the workout", { try storage.finishWorkout(at: moment) }) else { return }
        felt(.finished)
        ended()
    }

    /// Makes a write and reads the workout back. False when the write failed: the alert says so and nothing on
    /// the screen changes. A workout no longer in progress is left to `ended`.
    @discardableResult
    private func write(_ title: String, _ change: () throws -> Void) -> Bool {
        if let failed = StorageFailure.writing(title, logger: logger, change) {
            failureTitle = title
            failure = failed
            return false
        }
        do {
            if let read = try storage.openWorkout() { show(read) }
        } catch {
            failureTitle = "Could not read the workout"
            failure = StorageFailure(reason: String(describing: error))
        }
        return true
    }

    /// Plays `moment`'s tap, Ben's pick (decision 2A; `WorkoutMoment.tap`): the screen's `sensoryFeedback` keys on
    /// `felt`.
    private func felt(_ moment: WorkoutMoment) {
        guard let tap = moment.tap else { return }
        felt = Felt(tap: tap, count: (felt?.count ?? 0) + 1)
    }
}
