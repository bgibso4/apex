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
        /// Discard workout.
        case discard
        /// A workout started more than four hours ago, found on opening (decision 4, default B).
        case stale
    }

    /// As Home's last read found it: an exercise edited while the workout runs is named as edited. Nil for a
    /// workout without a program (`session` is then `Program.Session.withoutProgram`).
    public internal(set) var program: Program?
    public internal(set) var session: Program.Session
    public internal(set) var record: WorkoutRecord
    /// What the program plans with what was logged laid over it.
    public internal(set) var workout: LiveWorkout
    /// The part on show.
    public private(set) var part: WorkoutPart
    /// The exercise whose card is open. One at a time.
    public internal(set) var openExercise: Exercise.ID?
    /// Whoever shows the workout pushes an exercise's Exercise detail (the card's Detail).
    package var openDetail: (Exercise) -> Void = { _ in }
    public var question: Question?
    /// The skip sheet is open: Finish workout was tapped while an exercise had nothing logged.
    public var isSkipping = false
    /// The reason picked last on the skip sheet: its link gives it to the rows without one. Not stored: a kill
    /// forgets it, and the link waits for the next pick.
    var lastReason: SkipReason?
    /// The set editor, while its sheet is open: changed by the sheet, kept by ✓ (`saveEdit`).
    public var editor: SetEditor?
    /// The Note sheet while it is open: the draft is the screen's until ✓.
    public var noteSheet: NoteSheet?
    /// Reorder's sheet while it is open: the order is the screen's until ✓.
    public var reorderSheet: ReorderSheet?
    /// Edit sets is open: each exercise's change held until ✓, by its id (an exercise not in it is unchanged).
    /// Nil while it is closed.
    public internal(set) var setsDraft: [Exercise.ID: SetsEdit]?
    /// ✕ was tapped in Edit sets with changes made: the system's dialog asks to discard them.
    public var isAskingToDiscardSets = false
    /// Swap's or Add exercise's sheet while it is open.
    public var picker: ExercisePicker?
    /// The tap played last: the screen's `sensoryFeedback` plays each new one (Ben's picks, `WorkoutMoment`).
    public private(set) var felt: Felt?
    /// A write that failed: the alert says it, and nothing else changed.
    public var failure: StorageFailure?
    public internal(set) var failureTitle = ""

    let storage: any WorkoutStorage & HistoryStorage & ExercisesStorage & UnitsStorage
    let maxes: [Exercise.ID: Double]
    /// What was done in each exercise the last time: read as the workout opens, and for an exercise swapped in or
    /// added as it comes in.
    var last: [Exercise.ID: LastTime]
    /// What each exercise's PRs are judged against: read as `last` is, since nothing logged in the workout changes
    /// its history until it is finished.
    var histories: [Exercise.ID: LiftHistory]
    /// The exercises `last` and `histories` have been read for, found or not.
    var historiesRead: Set<Exercise.ID>
    /// Every weight the workout shows goes through it: the Weight setting, read as the workout opens and on every
    /// read after (`show(_:of:)`), so a change in Settings shows on the next read.
    var measures: Measures = .standard
    /// The Weight setting's read is failing and its alert has been raised: it is not raised again until a read works.
    var unitsUnread = false
    let now: () -> Date
    let zone: () -> TimeZone
    /// Called when the workout is no longer in progress: finished, with what Workout complete shows of it, or
    /// discarded, with nothing.
    private let ended: (WorkoutComplete?) -> Void
    /// The four-hour question was answered Resume: it is not asked again for this workout.
    var resumedOld = false
    let logger = Logger(subsystem: "com.cadre.apex", category: "ScreenModels")

    /// How old an unfinished workout may be before opening it asks what to do (the old app's four hours).
    static let staleAfter: TimeInterval = 4 * 60 * 60

    package init(
        program: Program?,
        session: Program.Session,
        record: WorkoutRecord,
        storage: any WorkoutStorage & HistoryStorage & ExercisesStorage & UnitsStorage,
        maxes: [Exercise.ID: Double],
        now: @escaping () -> Date,
        zone: @escaping () -> TimeZone,
        ended: @escaping (WorkoutComplete?) -> Void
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
        let ids = session.exercises.map(\.exercise.id) + record.changes.map(\.exerciseID)
        historiesRead = Set(ids)
        var read: (last: [Exercise.ID: LastTime], histories: [Exercise.ID: LiftHistory]) = ([:], [:])
        do {
            read = (try storage.lastTimes(of: ids), try storage.liftHistories(of: ids))
        } catch {
            logger.error("Could not read the last sets: \(String(describing: error), privacy: .public)")
            failed = StorageFailure(reason: String(describing: error))
        }
        (last, histories) = read
        workout = LiveWorkout(
            program: program,
            session: session,
            record: record,
            maxes: maxes,
            last: read.last,
            histories: read.histories
        )
        if let failed {
            failureTitle = "Could not read your last sets"
            failure = failed
        }
        part = session.warmUp.isEmpty ? .exercises : .warmUp
        openExercise = workout.firstUnfinished
        readMeasures()
        // The workout above was planned in pounds, before the setting could be read.
        if measures.units.weight != .pounds { rebuild() }
        askIfOld()
    }

    /// The tabs across the top: the parts the session has, or none when it has only exercises.
    public var parts: [WorkoutPart] {
        let parts: [WorkoutPart] =
            (session.warmUp.isEmpty ? [] : [.warmUp]) + [.exercises]
            + (session.postWorkout.isEmpty ? [] : [.postWorkout])
        return parts.count == 1 ? [] : parts
    }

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
    /// buttons"). Continue turns blue once its part is done: every protocol ticked, or every exercise started or
    /// running (`LiveWorkout.untouched`).
    public func endButton(of part: WorkoutPart) -> EndButton {
        guard part == parts.last || parts.isEmpty else {
            let done =
                part == .exercises ? workout.notStarted == 0 : protocols(of: part).allSatisfy(\.isTicked)
            return .continue(isReady: done)
        }
        return .finish(workout.finish)
    }

    /// The heading's note of the superset at `place`: the round it is on (the fewest rounds a member has logged,
    /// plus one), or that every round is done.
    public func roundNote(ofSuperset place: Int) -> RoundNote {
        let members = workout.exercises.filter { $0.superset == place }
        let rounds = members.map(\.rows.count).max() ?? 0
        guard !members.allSatisfy(\.isFinished) else { return RoundNote(text: "✓ \(rounds) rounds", isDone: true) }
        let round = (members.map { $0.rows.filter(\.isLogged).count }.min() ?? 0) + 1
        return RoundNote(text: "Round \(min(round, rounds)) of \(rounds)", isDone: false)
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

    // MARK: What a tap does

    /// A set's tick: logs the set with its numbers, or takes a logged one back; on a timed card, ▶ and ■
    /// (`tickTimed`). A set that cannot be logged yet (a weight not entered) opens the set editor on it, and ✓
    /// there logs it, or starts it (Ben's report, 2026-12-01: a tick that did nothing read as logging broken).
    public func tick(_ exerciseID: Exercise.ID, set number: Int) {
        // In Edit sets a logged set's tick stays as it is, and a set not logged shows its bin.
        guard
            !isEditingSets,
            let entry = workout.exercises.first(where: { $0.exercise.id == exerciseID }),
            let row = entry.rows.first(where: { $0.number == number })
        else { return }
        if row.isLogged {
            if write("Could not take the set back", { try storage.unlogSet(exerciseID: exerciseID, number: number) }) {
                felt(.setUnlogged)
            }
            return
        }
        guard workout.canLog(exerciseID, number) else {
            openEditor(exerciseID, set: number, ticksOnKeep: true)
            return
        }
        if entry.isClocked {
            tickTimed(exerciseID, set: number)
        } else {
            log(exerciseID, set: number)
        }
    }

    /// Logs a set that can be logged and is not, with its numbers, then hands the card on. Anything else is left
    /// as it is: it never takes a set back and never opens the editor, so the editor's ✓ can call it.
    func log(_ exerciseID: Exercise.ID, set number: Int) {
        guard
            workout.canLog(exerciseID, number),
            let entry = workout.exercises.first(where: { $0.exercise.id == exerciseID }),
            let row = entry.rows.first(where: { $0.number == number }), !row.isLogged
        else { return }
        let done = write("Could not log the set") {
            try storage.logSet(exerciseID: exerciseID, number: number, values: row.values, at: now(), in: zone())
        }
        guard done else { return }
        let isRecord = workout.exercises.first { $0.exercise.id == exerciseID }?.isRecord(number) == true
        felt(isRecord ? .personalRecord : .setLogged)
        handOn(from: exerciseID)
    }

    /// After a set of `exerciseID` is logged: its last set holds the card open for its RPE row, or for its
    /// progression prompt; a superset's member otherwise hands on to the next.
    func handOn(from exerciseID: Exercise.ID) {
        guard let entry = workout.exercises.first(where: { $0.exercise.id == exerciseID }) else { return }
        // Held open for its RPE row, or for its progression prompt (a last set ticked again after an answer).
        guard !isWaitingForRating(exerciseID), !entry.isAsking else {
            openExercise = exerciseID
            return
        }
        if let place = entry.superset, let next = workout.openMember(ofSuperset: place) {
            openExercise = next
        } else if entry.isFinished {
            // Finished again after a rating: it hands on as a rating would.
            openExercise = workout.firstUnfinished ?? exerciseID
        }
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

    /// Finish workout, on the last part or in the menu: opens the skip sheet first while an exercise has nothing
    /// logged (issue 152, item 6: Ben, "follow the mock").
    public func askToFinish() {
        if case .left = workout.finish {
            isSkipping = true
        } else {
            finish(at: now())
        }
    }

    /// The skip sheet's Finish workout: the exercises with nothing logged are skipped, with the reasons given.
    /// The sheet closes only once the workout is finished: a write that fails is said in it.
    public func confirmFinish() {
        if finish(at: now()) { isSkipping = false }
    }

    public func askToDiscard() { question = .discard }

    /// Discard workout: nothing logged in it is kept.
    public func confirmDiscard() {
        guard write("Could not discard the workout", { try storage.discardWorkout() }) else { return }
        ended(nil)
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

    // MARK: Writing

    /// Finishes the workout and hands on Workout complete. Its success haptic plays as that screen arrives: this
    /// model's screen leaves with the tap.
    @discardableResult
    private func finish(at moment: Date) -> Bool {
        guard write("Could not finish the workout", { try storage.finishWorkout(at: moment) }) else { return false }
        ended(
            WorkoutComplete(
                program: program,
                session: session,
                record: record.finished(at: moment, running: workout.running),
                histories: histories,
                measures: measures))
        return true
    }

    /// Makes a write and reads the workout back. False when the write failed: the alert says so and nothing on
    /// the screen changes. A workout no longer in progress is left to `ended`.
    @discardableResult
    func write(_ title: String, _ change: () throws -> Void) -> Bool {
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
    func felt(_ moment: WorkoutMoment) {
        guard let tap = moment.tap else { return }
        felt = Felt(tap: tap, count: (felt?.count ?? 0) + 1)
    }
}

// MARK: The parts

extension LiveWorkoutModel {
    public func show(_ part: WorkoutPart) { self.part = part }

    /// Continue: the next part.
    public func continueOn() {
        guard let index = parts.firstIndex(of: part), parts.indices.contains(index + 1) else { return }
        part = parts[index + 1]
    }
}
