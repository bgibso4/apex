/// Edit sets' changes laid onto a workout as stored (plan 2026-12-03-edit-sets): what the edit view draws before
/// ✓, by the rule ✓'s one write keeps it (`WorkoutStorage.editSets`).
extension WorkoutRecord {
    /// This workout with `edits`: each exercise's count, its removed sets gone, every set after one moved down with
    /// its timer, and its added sets after the last, not logged.
    public func applying(_ edits: [SetsEdit]) -> WorkoutRecord {
        guard !edits.isEmpty else { return self }
        var sets = self.sets
        var timer = self.timer
        var counts = setCounts
        for edit in edits {
            func moved(_ number: Int) -> Int { number - edit.removed.count { $0 < number } }
            sets = sets.compactMap { set in
                guard set.exerciseID == edit.exerciseID else { return set }
                guard !edit.removed.contains(set.number) else { return nil }
                return LoggedSet(
                    exerciseID: set.exerciseID,
                    number: moved(set.number),
                    values: set.values,
                    loggedAt: set.loggedAt,
                    restSkipped: set.restSkipped
                )
            }
            let first = edit.count - edit.added.count + 1
            sets += edit.added.enumerated().map { offset, values in
                LoggedSet(exerciseID: edit.exerciseID, number: first + offset, values: values, loggedAt: nil)
            }
            if let running = timer, running.exerciseID == edit.exerciseID {
                timer =
                    edit.removed.contains(running.number)
                    ? nil
                    : WorkoutTimer(
                        exerciseID: running.exerciseID, number: moved(running.number), startedAt: running.startedAt)
            }
            counts[edit.exerciseID] = edit.count
        }
        return WorkoutRecord(
            week: week,
            sessionID: sessionID,
            startedAt: startedAt,
            zone: zone,
            finishedAt: finishedAt,
            sets: sets.sorted { ($0.exerciseID, $0.number) < ($1.exerciseID, $1.number) },
            ticked: ticked,
            ratings: ratings,
            timer: timer,
            answers: answers,
            skipReasons: skipReasons,
            notes: notes,
            order: order,
            changes: changes,
            setCounts: counts,
            id: id
        )
    }
}
