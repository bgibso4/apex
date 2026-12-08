/// What the store reports beyond SQLite's own errors. The app only logs an error from the store, so no case is
/// public yet.
package enum StoreError: Error, Equatable {
    /// A newer build has migrated this database. An older build never writes to it.
    case newerSchema
    /// A column that holds a day holds this instead.
    case notADay(String)
    /// A column that holds a day of the week holds this instead.
    case notAWeekday(String)
    /// A workout could not start: no program is active, or one is already in progress.
    case notStarted
    /// A change to the workout in progress, with none in progress.
    case noWorkout
    /// A timed set was started while another ran.
    case timerRunning
    /// Swap or Add exercise with an exercise the workout already holds, planned and stood in for included.
    case alreadyInWorkout(String)
    /// A column that holds a moment holds this instead.
    case notAMoment(String)
    /// A column that holds a time zone holds one this phone does not know.
    case notATimeZone(String)
    /// A column that holds the progression prompt's up or down holds this instead.
    case notADirection(String)
    /// A column that holds why an exercise was skipped holds this instead.
    case notASkipReason(String)
    /// A column that holds why an exercise was swapped holds this instead (a newer build's reason).
    case notASwapReason(String)
    /// A column that holds a record's id holds this instead.
    case notAnID(String)
    /// An edit to a finished workout ends it before it starts.
    case endsBeforeItStarts
    /// An edit to a finished workout, with no finished workout of that id.
    case noFinishedWorkout
    /// Bringing the old records over, into a database that holds a row: it runs into an empty one only.
    case notEmpty
    /// Bringing the old records over, from a file that is not the old app's database at version 17: the version
    /// it holds, or `none`.
    case notTheOldApp(String)
    /// A column that holds what an exercise is (its muscle, equipment or lift type) holds what this build has not.
    case notAnExerciseValue(String)
    /// A column that holds where a run was run holds what this build has not.
    case notAPlace(String)
    /// Swap of an exercise the workout did not add (a planned one is swapped, not replaced).
    case notAdded(String)
    /// Swap of an added exercise with a set of it logged: those sets would be lost.
    case setsLogged(String)
    /// A restore from a copy SQLite finds damaged.
    case notASoundCopy
}

/// The app shows a failure's reason as it is (`StorageFailure`), so each case says what happened.
extension StoreError: CustomStringConvertible {
    package var description: String {
        switch self {
        case .newerSchema: "A newer build of the app has changed this database, and this build cannot use it."
        case .notASoundCopy: "The copy is damaged: nothing was restored."
        case .notADay(let text): "The database holds a day that no calendar has: \(text)"
        case .notAWeekday(let text): "The database holds a day of the week that no week has: \(text)"
        case .notStarted: "No workout was started: no program is active, or a workout is already in progress."
        case .noWorkout: "No workout is in progress: the change was not kept."
        case .timerRunning: "A timed set is already running: no other set was started."
        case .alreadyInWorkout(let id): "The workout already holds \(id): it was not added again."
        case .notAMoment(let text): "The database holds a moment that no clock has: \(text)"
        case .notATimeZone(let text): "The database holds a time zone this phone does not know: \(text)"
        case .notADirection(let text): "The database holds a progression that is neither up nor down: \(text)"
        case .notASkipReason(let text): "The database holds a reason for a skip that the menu does not have: \(text)"
        case .notASwapReason(let text): "The database holds a reason for a swap that the menu does not have: \(text)"
        case .notAnID(let text): "The database holds a record's id that is no id: \(text)"
        case .endsBeforeItStarts: "The session would end before it starts: the change was not kept."
        case .notEmpty: "The old records go only into an empty database: nothing was brought over."
        case .notTheOldApp(let version):
            "The file is not the old app's database at version 17 (it holds version \(version)): nothing was brought over."
        case .noFinishedWorkout: "The session is no longer there: the change was not kept."
        case .notAnExerciseValue(let text): "The database holds an exercise's value this build does not have: \(text)"
        case .notAPlace(let text): "The database holds a run's place this build does not have: \(text)"
        case .notAdded(let id): "The workout did not add \(id): nothing was swapped."
        case .setsLogged(let id): "A set of \(id) is logged: it was not swapped, so the set is kept."
        }
    }
}
