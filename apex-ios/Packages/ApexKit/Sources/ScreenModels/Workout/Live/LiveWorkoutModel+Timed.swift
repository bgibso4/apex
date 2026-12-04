import Foundation
import Training

/// Timed sets (APEX README, "Workout session, timed sets"; workout-notes, "Timed sets"): ▶ starts the next set, ■
/// logs the time done, a set time logs itself as it reaches zero; a set to failure counts up until ■. The running
/// set is stored as it starts (decision 4B), so a kill finds it running, or run out at its moment. Each start, stop
/// and run-out plays Ben's pick for a timed set.
extension LiveWorkoutModel {
    /// ▶ or ■ on a timed card: stops the set running, or starts it when it is the next and none runs. Any other
    /// does nothing (the live demo).
    func tickTimed(_ exerciseID: Exercise.ID, set number: Int) {
        if let running = workout.running, running.exerciseID == exerciseID, running.number == number {
            logTimed(running, seconds: running.secondsDone(at: now()), at: now())
        } else {
            start(exerciseID, set: number)
        }
    }

    /// Starts set `number` when ▶ may (`LiveWorkout.canStart`); else nothing. Never logs and never opens the
    /// editor, so the editor's ✓ can call it. Its numbers are kept with it, so Finish or the run's end can log the
    /// time done (issue 152, item 17).
    func start(_ exerciseID: Exercise.ID, set number: Int) {
        guard
            workout.canStart(exerciseID, number),
            let entry = workout.exercises.first(where: { $0.exercise.id == exerciseID }),
            let row = entry.rows.first(where: { $0.number == number })
        else { return }
        var values = row.values
        // A set to failure runs with no set time, whatever it held before (taken back, or typed): the store's
        // Finish reads a time stored with it as its cap (the review of #246).
        if entry.planned.amount == .toFailure { values.seconds = nil }
        let done = write("Could not start the set") {
            try storage.startTimer(exerciseID: exerciseID, number: number, values: values, at: now(), in: zone())
        }
        if done { felt(.timedSet) }
    }

    /// Whether the set running has run out at `moment`: what the screen watches, once a second and as it appears.
    public func timerRanOut(at moment: Date) -> Bool {
        workout.running?.endsAt.map { $0 <= moment } ?? false
    }

    /// Logs the set running when it has run out: its set time, at the moment it ran out, however long ago (a kill,
    /// the app in the background). Else nothing.
    public func settleTimer() {
        guard let running = workout.running, let endsAt = running.endsAt, let seconds = running.seconds,
            endsAt <= now()
        else { return }
        logTimed(running, seconds: seconds, at: endsAt)
    }

    /// What the clock at a card's right shows at `moment`: the set running, unlabelled, counting down (or up, to
    /// failure); else the
    /// rest an exercise on its own started, labelled Rest on a timed card only (APEX README: "the running set shows
    /// the bare time, and the rest that follows is labelled Rest"). A superset's rest is its heading's.
    public func clock(of exerciseID: Exercise.ID, at moment: Date) -> CardClock? {
        guard let entry = workout.exercises.first(where: { $0.exercise.id == exerciseID }) else { return nil }
        if let running = workout.running, running.exerciseID == exerciseID {
            let shown =
                running.endsAt.map { max(0, $0.timeIntervalSince(moment).rounded(.up)) }
                ?? max(0, moment.timeIntervalSince(running.startedAt).rounded(.down))
            return CardClock(label: nil, time: Self.clock(shown), isRest: false)
        }
        guard entry.superset == nil, workout.rest(at: moment)?.exerciseID == exerciseID,
            let left = restLeft(at: moment)
        else { return nil }
        return CardClock(label: entry.isClocked ? "Rest" : nil, time: left, isRest: true)
    }

    private func logTimed(_ running: LiveWorkout.Running, seconds: Int, at moment: Date) {
        guard
            let row = workout.exercises.first(where: { $0.exercise.id == running.exerciseID })?
                .rows.first(where: { $0.number == running.number })
        else { return }
        var values = row.values
        values.seconds = seconds
        let done = write("Could not log the set") {
            try storage.logSet(
                exerciseID: running.exerciseID, number: running.number, values: values, at: moment, in: zone())
        }
        guard done else { return }
        felt(.timedSet)
        handOn(from: running.exerciseID)
    }

    /// "4:22", "1:04:22".
    public nonisolated static func clock(_ interval: TimeInterval) -> String {
        let seconds = max(0, Int(interval))
        let (hours, rest) = seconds.quotientAndRemainder(dividingBy: 3600)
        let (minutes, secs) = rest.quotientAndRemainder(dividingBy: 60)
        let tail = String(format: "%02d", secs)
        return hours > 0 ? "\(hours):" + String(format: "%02d", minutes) + ":\(tail)" : "\(minutes):\(tail)"
    }
}
