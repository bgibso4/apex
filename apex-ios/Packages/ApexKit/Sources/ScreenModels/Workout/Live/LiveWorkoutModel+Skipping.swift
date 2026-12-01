import Training

/// The skip sheet (issue 152, item 6; APEX README, "Workout session, skip sheet"): Finish workout's question while an
/// exercise has nothing logged. Each reason is kept as it is picked (decision 4B), so a kill finds it; Finish
/// workout (`confirmFinish`) records the rest as skipped by finishing.
extension LiveWorkoutModel {
    /// The skip sheet's Keep going: it closes, and the reasons stay for the next time it opens.
    public func keepGoing() { isSkipping = false }

    /// The skip sheet as the workout stands.
    public var skipSheet: SkipSheet { SkipSheet(workout, reasons: record.skipReasons, last: lastReason) }

    /// A reason picked in a row's menu: kept, or, when it is the one the row has, cleared (the demo).
    public func skip(_ exerciseID: Exercise.ID, because reason: SkipReason) {
        let clearing = record.skipReasons[exerciseID] == reason
        let done = write("Could not keep the reason") {
            try storage.skip([exerciseID], because: clearing ? nil : reason)
        }
        if done, !clearing { lastReason = reason }
    }

    /// The demo's "Use <reason> for the rest": the reason picked last, for every row without one.
    public func useLastReasonForTheRest() {
        guard let lastReason else { return }
        let open = skipSheet.rows.filter { $0.reason == nil }.map(\.id)
        write("Could not keep the reason") { try storage.skip(open, because: lastReason) }
    }
}
